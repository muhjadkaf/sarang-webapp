import * as THREE from 'three';
import * as audio from './audio.js';
import sceneDoc from '../scene.json';
import { createTimelinePlayer, normalizeTimeline } from './timeline.js';

const STORAGE_KEY = 'sarang.theater.layout.v1';
const OVERRIDES_KEY = 'sarang.theater.overrides.v1';
const TIMELINE_KEY = 'sarang.theater.timeline.v1';
const HISTORY_LIMIT = 60;

// Latar panggung bukan properti yang perlu diedit; mengecualikannya membuat
// ketukan di area kosong membatalkan pilihan, bukan menyeret lantai/dinding.
const ENV_NAMES = new Set(['stage-floor', 'stage-wall', 'stage-slat', 'stage-shadow']);

const OBJECT_TYPES = {
  bottle: { label: 'Botol', make: () => new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.14, 0.42, 24), new THREE.MeshStandardMaterial({ color: 0x7dd3fc, metalness: 0.2, roughness: 0.35 })) },
  box: { label: 'Kotak', make: () => new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.3, 0.3), new THREE.MeshStandardMaterial({ color: 0xfbbf24, roughness: 0.6 })) },
  sphere: { label: 'Bola', make: () => new THREE.Mesh(new THREE.SphereGeometry(0.18, 24, 24), new THREE.MeshStandardMaterial({ color: 0x34d399, roughness: 0.4 })) },
  plane: { label: 'Bidang', make: () => new THREE.Mesh(new THREE.PlaneGeometry(0.6, 0.4), new THREE.MeshStandardMaterial({ color: 0xffffff, side: THREE.DoubleSide })) },
};

export function createTheaterEditor({ world, canvas, onEditChange = null }) {
  const scene = world.threeScene;
  const camera = world.camera3d;
  const group = world.editorGroup;

  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  // Geser mengikuti bidang yang menghadap kamera supaya objek di atas garis
  // horizon (mis. botol di podium) tetap bisa dipindah.
  const dragPlane = new THREE.Plane();
  const dragNormal = new THREE.Vector3();
  const dragPoint = new THREE.Vector3();

  let editMode = false;
  let selected = null;
  let dragging = false;
  let dragMoved = false;
  let dragStart = null;
  let dragSnapshot = null;
  let dragOffset = new THREE.Vector3();
  let transformMode = 'move'; // move | rotate | scale
  let counter = 0;
  const objects = new Map(); // id -> Object3D (primitive buatan editor)
  const overrides = new Map(); // id -> posisi/rotasi/skala/visibilitas/warna

  // Riwayat editan (urungkan/ulangi) menyimpan potret layout + override.
  const history = [];
  const future = [];
  // Keyframe per adegan; diekspor ke scene.json lewat tombol Ekspor JSON.
  const timelines = loadTimelines();
  let playhead = 0;
  let preview = null; // { player, restore }
  let playing = false;
  let previewClock = 0;

  function loadTimelines() {
    try {
      const data = JSON.parse(localStorage.getItem(TIMELINE_KEY) || 'null');
      if (data && typeof data === 'object') return data;
    } catch {}
    return {};
  }

  function saveTimelines() {
    try { localStorage.setItem(TIMELINE_KEY, JSON.stringify(timelines)); } catch {}
  }

  function captureState() {
    return { layout: serializePrimitives(), overrides: Object.fromEntries(overrides) };
  }

  function snapshot() {
    history.push(JSON.stringify(captureState()));
    if (history.length > HISTORY_LIMIT) history.shift();
    future.length = 0;
  }

  // ---------- Identitas objek ----------
  // Urutan pencarian id: id semantik dari world (`hero`, `racks.filled`, ...),
  // nama objek, lalu jalur indeks pohon sebagai cadangan. Id semantik tidak
  // berubah saat urutan anak scene diubah versi berikutnya.
  function legacyIdOf(obj) {
    const parts = [];
    let cur = obj;
    while (cur && cur !== scene && cur.parent) {
      parts.unshift(cur.parent.children.indexOf(cur));
      cur = cur.parent;
    }
    return `scene:${parts.join('.')}`;
  }

  function idOf(obj) {
    if (!obj) return null;
    if (!obj.userData) obj.userData = {};
    if (obj.userData.editorId) return obj.userData.editorId;
    obj.userData.editorId = (typeof world.idFor === 'function' && world.idFor(obj)) || legacyIdOf(obj);
    return obj.userData.editorId;
  }

  function isEnvironment(obj) {
    return ENV_NAMES.has(obj.name);
  }

  function isEditable(obj) {
    if (!obj || obj === scene || obj === camera || obj === group) return false;
    if (obj.isLight || obj.isCamera || obj.isScene) return false;
    // Partikel/garis bukan properti yang bisa digeser; kalau ikut ditembak
    // raycast, ia menutupi botol di depannya.
    if (obj.isPoints || obj.isLine || obj.isSprite) return false;
    if (obj.userData && obj.userData.isOutline) return false;
    return !isEnvironment(obj);
  }

  function isVisibleChain(obj) {
    for (let cur = obj; cur && cur !== scene; cur = cur.parent) {
      if (cur.visible === false) return false;
    }
    return true;
  }

  // ---------- Simpanan ----------
  function serializePrimitives() {
    const out = [];
    group.children.forEach((o) => {
      if (!o.userData || !o.userData.type) return;
      out.push({
        id: o.userData.id,
        type: o.userData.type,
        position: [o.position.x, o.position.y, o.position.z],
        rotation: [o.rotation.x, o.rotation.y, o.rotation.z],
        scale: [o.scale.x, o.scale.y, o.scale.z],
        color: o.userData.color ?? null,
        visible: o.visible,
      });
    });
    return out;
  }

  // Catat hanya objek yang benar-benar disentuh; objek bawaan panggung
  // disimpan sebagai override, primitif sudah tersimpan di layout.
  function mark(obj) {
    if (!obj || obj.parent === group || !isEditable(obj)) return;
    const data = {
      position: [obj.position.x, obj.position.y, obj.position.z],
      rotation: [obj.rotation.x, obj.rotation.y, obj.rotation.z],
      scale: [obj.scale.x, obj.scale.y, obj.scale.z],
      visible: obj.visible,
    };
    const color = obj.material?.color;
    if (color) data.color = `#${color.getHexString()}`;
    overrides.set(idOf(obj), data);
  }

  function save() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(serializePrimitives()));
      localStorage.setItem(OVERRIDES_KEY, JSON.stringify(Object.fromEntries(overrides)));
    } catch {}
    refreshProps();
  }

  function load() {
    try {
      const data = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
      if (Array.isArray(data)) {
        clearPrimitives();
        data.forEach((d) => spawn(d.type, d, false));
      }
    } catch {}
    try {
      const data = JSON.parse(localStorage.getItem(OVERRIDES_KEY) || 'null');
      if (data && typeof data === 'object') {
        overrides.clear();
        Object.entries(data).forEach(([key, value]) => overrides.set(key, value));
        applyOverrides();
      }
    } catch {}
  }

  function clearPrimitives() {
    while (group.children.length) {
      const o = group.children[0];
      group.remove(o);
      if (o.userData) objects.delete(o.userData.id);
    }
  }

  function applyOverrides() {
    if (!overrides.size) return;
    const targets = new Map();
    scene.traverse((obj) => {
      if (!isEditable(obj)) return;
      // Id jalur lama tetap dikenali supaya editan tersimpan sebelum pembaruan
      // ini tidak hilang saat id semantik diperkenalkan.
      for (const id of [idOf(obj), legacyIdOf(obj)]) {
        if (!targets.has(id)) targets.set(id, obj);
      }
    });
    overrides.forEach((ov, id) => {
      const target = targets.get(id);
      if (!target) return;
      if (ov.position) target.position.set(ov.position[0], ov.position[1], ov.position[2]);
      if (ov.rotation) target.rotation.set(ov.rotation[0], ov.rotation[1], ov.rotation[2]);
      if (ov.scale) target.scale.set(ov.scale[0], ov.scale[1], ov.scale[2]);
      if (typeof ov.visible === 'boolean') target.visible = ov.visible;
      if (ov.color && target.material?.color) {
        try { target.material.color.set(ov.color); } catch {}
      }
    });
  }

  // ---------- Objek baru ----------
  function nextPrimitiveId(type) {
    let id;
    do { id = `${type}-${++counter}`; } while (objects.has(id));
    return id;
  }

  function spawn(type, data = {}, notify = true) {
    const factory = OBJECT_TYPES[type];
    if (!factory) return null;
    if (notify) snapshot();
    const obj = factory.make();
    obj.userData.id = data.id ?? nextPrimitiveId(type);
    obj.userData.editorId = obj.userData.id;
    obj.userData.type = type;
    obj.userData.color = data.color ?? null;
    if (data.position) obj.position.set(data.position[0], data.position[1], data.position[2]);
    else obj.position.set((Math.random() - 0.5) * 2, 0.3, (Math.random() - 0.5) * 2);
    if (data.rotation) obj.rotation.set(data.rotation[0], data.rotation[1], data.rotation[2]);
    if (data.scale) obj.scale.set(data.scale[0], data.scale[1], data.scale[2]);
    if (data.color && obj.material) obj.material.color.set(data.color);
    const outline = new THREE.BoxHelper(obj, 0x00ffff);
    outline.visible = false;
    outline.userData = outline.userData || {};
    outline.userData.isOutline = true;
    obj.userData.outline = outline;
    group.add(obj);
    group.add(outline);
    objects.set(obj.userData.id, obj);
    world.invalidateTargets?.();
    if (notify) { select(obj); save(); audio.playClick(); }
    return obj;
  }

  function removeSelected() {
    if (!selected) return;
    snapshot();
    const o = selected;
    deselect();
    if (o.parent === group && o.userData && o.userData.type) {
      if (o.userData.outline) group.remove(o.userData.outline);
      group.remove(o);
      objects.delete(o.userData.id);
      overrides.delete(o.userData.id);
    } else {
      // Objek bawaan panggung tidak dihapus; cukup disembunyikan.
      o.visible = false;
      mark(o);
    }
    save();
    audio.playClick();
  }

  // ---------- Pilih / geser ----------
  function setPointer(e) {
    const rect = canvas.getBoundingClientRect();
    pointer.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
  }

  function select(obj) {
    if (selected && selected.userData && selected.userData.outline) selected.userData.outline.visible = false;
    selected = obj;
    if (!obj) { refreshProps(); return; }
    if (!obj.userData) obj.userData = {};
    if (!obj.userData.outline && isEditable(obj)) {
      const outline = new THREE.BoxHelper(obj, 0xff00ff);
      outline.userData = outline.userData || {};
      outline.userData.isOutline = true;
      obj.userData.outline = outline;
      if (obj.parent) obj.parent.add(outline);
    }
    if (obj.userData.outline) obj.userData.outline.visible = isVisibleChain(obj);
    refreshProps();
  }

  function deselect() {
    if (selected && selected.userData && selected.userData.outline) selected.userData.outline.visible = false;
    selected = null;
    refreshProps();
  }

  function findRoot(obj) {
    let cur = obj;
    while (cur && cur.parent && cur.parent !== group && cur.parent !== scene) cur = cur.parent;
    return cur;
  }

  function onPointerDown(e) {
    if (!editMode) return;
    setPointer(e);
    raycaster.setFromCamera(pointer, camera);
    const candidates = scene.children.filter((o) => isEditable(o) && isVisibleChain(o));
    const hits = raycaster.intersectObjects(candidates, true);
    let root = null;
    for (const hit of hits) {
      const candidate = findRoot(hit.object);
      if (candidate && isEditable(candidate) && isVisibleChain(candidate)) { root = candidate; break; }
    }
    if (!root) { deselect(); return; }
    select(root);
    dragging = true;
    dragMoved = false;
    dragSnapshot = JSON.stringify(captureState());
    dragStart = {
      x: e.clientX,
      y: e.clientY,
      rotation: root.rotation.clone(),
      scale: root.scale.clone(),
    };
    if (transformMode === 'move') {
      camera.getWorldDirection(dragNormal);
      dragPlane.setFromNormalAndCoplanarPoint(dragNormal, root.position);
      if (raycaster.ray.intersectPlane(dragPlane, dragPoint)) dragOffset.copy(root.position).sub(dragPoint);
    }
    try { canvas.setPointerCapture?.(e.pointerId); } catch {}
  }

  function onPointerMove(e) {
    if (!editMode || !dragging || !selected) return;
    if (transformMode === 'move') {
      setPointer(e);
      raycaster.setFromCamera(pointer, camera);
      if (raycaster.ray.intersectPlane(dragPlane, dragPoint)) {
        selected.position.copy(dragPoint).add(dragOffset);
        dragMoved = true;
      }
    } else if (dragStart) {
      const dx = (e.clientX - dragStart.x) / Math.max(1, canvas.clientWidth);
      const dy = (e.clientY - dragStart.y) / Math.max(1, canvas.clientHeight);
      if (Math.abs(dx) + Math.abs(dy) < 0.002) return;
      if (transformMode === 'rotate') {
        selected.rotation.set(
          dragStart.rotation.x + dy * Math.PI,
          dragStart.rotation.y + dx * Math.PI * 2,
          dragStart.rotation.z,
        );
      } else if (transformMode === 'scale') {
        const factor = Math.max(0.1, 1 + (dx - dy) * 2);
        selected.scale.set(
          dragStart.scale.x * factor,
          dragStart.scale.y * factor,
          dragStart.scale.z * factor,
        );
      }
      dragMoved = true;
    }
    selected.userData?.outline?.update?.();
    refreshProps();
  }

  function onPointerUp() {
    if (!dragging) return;
    dragging = false;
    if (dragMoved && selected) {
      if (dragSnapshot) {
        history.push(dragSnapshot);
        if (history.length > HISTORY_LIMIT) history.shift();
        future.length = 0;
      }
      mark(selected);
      save();
    }
    dragMoved = false;
    dragStart = null;
    dragSnapshot = null;
  }

  function onKeyDown(e) {
    if (!editMode) return;
    const editingField = e.target instanceof HTMLElement && e.target.tagName === 'INPUT';
    const mod = e.ctrlKey || e.metaKey;
    if (mod && e.key.toLowerCase() === 'z') {
      e.preventDefault();
      if (e.shiftKey) redo(); else undo();
      return;
    }
    if (mod && e.key.toLowerCase() === 'y') {
      e.preventDefault();
      redo();
      return;
    }
    if ((e.key === 'Delete' || e.key === 'Backspace') && !editingField) removeSelected();
    if (e.key === 'Escape') deselect();
    if (!selected) return;
    const step = e.shiftKey ? 0.1 : 0.01;
    let changed = false;
    if (e.key === 'ArrowLeft') { selected.position.x -= step; changed = true; }
    if (e.key === 'ArrowRight') { selected.position.x += step; changed = true; }
    if (e.key === 'ArrowUp') { selected.position.z -= step; changed = true; }
    if (e.key === 'ArrowDown') { selected.position.z += step; changed = true; }
    if (changed) {
      snapshot();
      selected.userData?.outline?.update?.();
      mark(selected);
      save();
    }
  }

  // Jawaban untuk konsol/debug: objek yang terlihat di adegan aktif saat ini.
  function targets() {
    const rect = canvas.getBoundingClientRect();
    const out = [];
    scene.children.forEach((obj) => {
      if (!isEditable(obj) || !isVisibleChain(obj)) return;
      const box = new THREE.Box3().setFromObject(obj);
      if (box.isEmpty()) return;
      const center = box.getCenter(new THREE.Vector3()).project(camera);
      out.push({
        id: idOf(obj),
        type: obj.userData?.type ?? (obj.name || obj.type || 'objek'),
        children: obj.children.length,
        x: Math.round(rect.left + ((center.x + 1) / 2) * rect.width),
        y: Math.round(rect.top + ((1 - center.y) / 2) * rect.height),
      });
    });
    return out;
  }

  function selectById(id) {
    let target = null;
    scene.children.some((obj) => {
      if (!isEditable(obj) || idOf(obj) !== id) return false;
      target = obj;
      return true;
    });
    if (!target) return false;
    select(target);
    return true;
  }

  // ---------- UI panel ----------
  // Panel ramah ponsel: ringkas, bisa dilipat, tombol besar, di bawah layar.
  const compactScreen = () => window.matchMedia('(max-width: 719px)').matches;
  const panel = document.createElement('div');
  panel.id = 'theater-editor-panel';
  panel.innerHTML = `
    <div class="te-head">
      <strong>Editor Teater</strong>
      <button type="button" data-act="panel" aria-expanded="false" aria-controls="theater-editor-tools">Buka panel</button>
    </div>
    <button type="button" data-act="toggle" class="primary te-edit-toggle">Masuk Mode Edit</button>
    <div data-section="tools" id="theater-editor-tools" class="te-tools" hidden>
      <div class="te-label">Mode transform</div>
      <div class="te-modes">
        <button type="button" data-mode="move" class="active">Pindah</button>
        <button type="button" data-mode="rotate">Putar</button>
        <button type="button" data-mode="scale">Skala</button>
      </div>
      <div class="te-label">Tambah objek</div>
      <div class="te-add">
        ${Object.keys(OBJECT_TYPES).map((k) => `<button type="button" data-add="${k}">${OBJECT_TYPES[k].label}</button>`).join('')}
      </div>
      <div class="te-label">Objek terpilih</div>
      <div data-props class="te-props"></div>
      <div class="te-label">Aksi</div>
      <div class="te-actions">
        <button type="button" data-act="delete">Hapus/Sembunyikan</button>
        <button type="button" data-act="deselect">Batalkan pilihan</button>
      </div>
      <div class="te-label">Timeline · <span data-tl-scene>boot</span></div>
      <div class="te-timeline">
        <input type="range" data-tl-range min="0" max="6" step="0.05" value="0" aria-label="Waktu timeline">
        <div class="te-timeline-row">
          <span data-tl-time>0.00 s</span>
          <label>Durasi <input type="number" data-tl-duration min="0.1" max="120" step="0.5" value="6"></label>
          <label>Loop
            <select data-tl-loop>
              <option value="once">Sekali</option>
              <option value="loop" selected>Ulang</option>
              <option value="pingpong">Bolak-balik</option>
            </select>
          </label>
        </div>
        <div class="te-actions">
          <button type="button" data-act="tl-play">Putar</button>
          <button type="button" data-act="tl-key">Simpan kunci</button>
          <button type="button" data-act="tl-clear">Hapus kunci objek</button>
        </div>
        <div data-tl-info class="te-info"></div>
      </div>
      <div class="te-label">Karya</div>
      <div class="te-actions">
        <button type="button" data-act="undo">Urungkan</button>
        <button type="button" data-act="redo">Ulangi</button>
        <button type="button" data-act="export">Ekspor JSON</button>
        <button type="button" data-act="import">Impor JSON</button>
        <button type="button" data-act="reset">Reset</button>
      </div>
      <input type="file" data-import accept="application/json,.json" hidden>
      <div data-info class="te-info">Tidak ada yang dipilih — ketuk objek di panggung</div>
    </div>
  `;
  document.body.appendChild(panel);

  function setPanelCollapsed(collapsed) {
    panel.classList.toggle('collapsed', collapsed);
    const toggle = panel.querySelector('[data-act="panel"]');
    toggle.textContent = collapsed ? 'Buka panel' : 'Tutup panel';
    toggle.setAttribute('aria-expanded', String(!collapsed));
  }

  setPanelCollapsed(compactScreen());

  const propsHost = panel.querySelector('[data-props]');
  function refreshProps() {
    propsHost.replaceChildren();
    if (!selected) {
      panel.querySelector('[data-info]').textContent = 'Tidak ada yang dipilih — ketuk objek di panggung';
      return;
    }
    const kind = selected.userData?.type ?? (selected.name || selected.type || 'objek');
    panel.querySelector('[data-info]').textContent = `Dipilih: ${idOf(selected)} · ${kind}`;
    const fields = [
      { label: 'X', get: () => selected.position.x, set: (v) => { selected.position.x = v; } },
      { label: 'Y', get: () => selected.position.y, set: (v) => { selected.position.y = v; } },
      { label: 'Z', get: () => selected.position.z, set: (v) => { selected.position.z = v; } },
      { label: 'Rot X', get: () => selected.rotation.x, set: (v) => { selected.rotation.x = v; } },
      { label: 'Rot Y', get: () => selected.rotation.y, set: (v) => { selected.rotation.y = v; } },
      { label: 'Rot Z', get: () => selected.rotation.z, set: (v) => { selected.rotation.z = v; } },
      { label: 'Skala X', get: () => selected.scale.x, set: (v) => { selected.scale.x = v; } },
      { label: 'Skala Y', get: () => selected.scale.y, set: (v) => { selected.scale.y = v; } },
      { label: 'Skala Z', get: () => selected.scale.z, set: (v) => { selected.scale.z = v; } },
    ];
    fields.forEach((f) => {
      const row = document.createElement('div');
      row.className = 'te-prop';
      const lbl = document.createElement('label');
      lbl.textContent = f.label;
      const inp = document.createElement('input');
      inp.type = 'number';
      inp.step = '0.01';
      inp.inputMode = 'decimal';
      inp.value = Number(f.get()).toFixed(3);
      inp.addEventListener('change', () => {
        const v = Number(inp.value);
        if (!Number.isFinite(v)) return;
        snapshot();
        f.set(v);
        selected.userData?.outline?.update?.();
        mark(selected);
        save();
      });
      row.append(lbl, inp);
      propsHost.append(row);
    });
    if (selected.material?.color) {
      const row = document.createElement('div');
      row.className = 'te-prop';
      const lbl = document.createElement('label');
      lbl.textContent = 'Warna';
      const inp = document.createElement('input');
      inp.type = 'color';
      inp.value = `#${selected.material.color.getHexString()}`;
      inp.addEventListener('change', () => {
        snapshot();
        selected.material.color.set(inp.value);
        selected.userData.color = inp.value;
        mark(selected);
        save();
      });
      row.append(lbl, inp);
      propsHost.append(row);
    }
    const visRow = document.createElement('div');
    visRow.className = 'te-prop te-check';
    const visLbl = document.createElement('label');
    visLbl.textContent = 'Terlihat';
    const visCb = document.createElement('input');
    visCb.type = 'checkbox';
    visCb.checked = selected.visible;
    visCb.addEventListener('change', () => {
      snapshot();
      selected.visible = visCb.checked;
      mark(selected);
      save();
    });
    visRow.append(visLbl, visCb);
    propsHost.append(visRow);
  }

  function updatePanel() {
    const tools = panel.querySelector('[data-section="tools"]');
    const toggle = panel.querySelector('[data-act="toggle"]');
    tools.hidden = !editMode;
    toggle.textContent = editMode ? 'Selesai edit' : 'Masuk Mode Edit';
    toggle.classList.toggle('primary', editMode);
    toggle.setAttribute('aria-pressed', String(editMode));
    document.body.classList.toggle('theater-edit-mode', editMode);
    canvas.style.touchAction = editMode ? 'none' : '';
    refreshProps();
    updateTimelineUI();
  }

  // ---------- Timeline: keyframe & pratinjau ----------
  function sceneTimeline(name = world.scene) {
    if (!timelines[name] || typeof timelines[name] !== 'object') {
      timelines[name] = { duration: 6, loop: 'loop', tracks: [] };
    }
    const tl = timelines[name];
    if (!Array.isArray(tl.tracks)) tl.tracks = [];
    if (!Number.isFinite(Number(tl.duration)) || Number(tl.duration) <= 0) tl.duration = 6;
    if (!['once', 'loop', 'pingpong'].includes(tl.loop)) tl.loop = 'loop';
    return tl;
  }

  function stopPreview() {
    playing = false;
    if (!preview) return;
    for (const [obj, snap] of preview.restore) {
      obj.position.copy(snap.position);
      obj.rotation.copy(snap.rotation);
      obj.scale.copy(snap.scale);
      obj.visible = snap.visible;
    }
    preview = null;
  }

  // Buang pratinjau tanpa memulihkan visibilitas: adegan baru sudah mengatur
  // visibilitasnya sendiri, kita hanya mengembalikan transformasi objek.
  function discardPreview() {
    playing = false;
    if (!preview) return;
    for (const [obj, snap] of preview.restore) {
      obj.position.copy(snap.position);
      obj.rotation.copy(snap.rotation);
      obj.scale.copy(snap.scale);
    }
    preview = null;
  }

  function rebuildPreview(at = playhead) {
    stopPreview();
    const tl = sceneTimeline();
    const normalized = normalizeTimeline(tl, {});
    if (!normalized) { preview = null; playhead = 0; updateTimelineUI(); return; }
    const restore = new Map();
    for (const track of normalized.tracks) {
      const obj = world.resolveTarget?.(track.id);
      if (obj && !restore.has(obj)) {
        restore.set(obj, {
          position: obj.position.clone(),
          rotation: obj.rotation.clone(),
          scale: obj.scale.clone(),
          visible: obj.visible,
        });
      }
    }
    const player = createTimelinePlayer({
      timeline: normalized,
      resolveTarget: (id) => world.resolveTarget?.(id) ?? null,
      onFinish: () => { playing = false; updateTimelineUI(); },
    });
    preview = { player, restore };
    playhead = player.seek(Math.max(0, Math.min(at, normalized.duration)));
    updateTimelineUI();
  }

  function saveKeyframe() {
    if (!selected) return false;
    const id = idOf(selected);
    const tl = sceneTimeline();
    const values = {
      position: [selected.position.x, selected.position.y, selected.position.z],
      rotation: [selected.rotation.x, selected.rotation.y, selected.rotation.z],
      scale: [selected.scale.x, selected.scale.y, selected.scale.z],
    };
    for (const [property, value] of Object.entries(values)) {
      let track = tl.tracks.find((t) => t.id === id && t.property === property);
      if (!track) { track = { id, property, keys: [] }; tl.tracks.push(track); }
      if (!Array.isArray(track.keys)) track.keys = [];
      const t = Number(playhead.toFixed(2));
      const existing = track.keys.find((k) => Math.abs(Number(k.t) - t) < 0.005);
      if (existing) { existing.v = value; existing.ease = 'easeInOut'; }
      else track.keys.push({ t, v: value, ease: 'easeInOut' });
      track.keys.sort((a, b) => a.t - b.t);
    }
    saveTimelines();
    rebuildPreview(playhead);
    return true;
  }

  function clearKeyframes() {
    if (!selected) return false;
    const id = idOf(selected);
    const tl = sceneTimeline();
    const before = tl.tracks.length;
    tl.tracks = tl.tracks.filter((track) => track.id !== id);
    saveTimelines();
    rebuildPreview(playhead);
    return tl.tracks.length !== before;
  }

  function updateTimelineUI() {
    const tl = sceneTimeline();
    const sceneLabel = panel.querySelector('[data-tl-scene]');
    if (sceneLabel) sceneLabel.textContent = world.scene ?? '—';
    const range = panel.querySelector('[data-tl-range]');
    const time = panel.querySelector('[data-tl-time]');
    const duration = panel.querySelector('[data-tl-duration]');
    const loop = panel.querySelector('[data-tl-loop]');
    const info = panel.querySelector('[data-tl-info]');
    if (range) { range.max = String(tl.duration); range.value = String(Math.min(playhead, tl.duration)); }
    if (time) time.textContent = `${playhead.toFixed(2)} s`;
    if (duration && document.activeElement !== duration) duration.value = String(tl.duration);
    if (loop) loop.value = tl.loop;
    if (info) {
      const keys = tl.tracks.reduce((sum, track) => sum + (track.keys?.length ?? 0), 0);
      info.textContent = keys
        ? `${tl.tracks.length} track · ${keys} kunci · ekspor agar dipakai semua penonton`
        : 'Belum ada kunci. Pilih objek, atur waktu, lalu Simpan kunci.';
    }
    const play = panel.querySelector('[data-act="tl-play"]');
    if (play) play.textContent = playing ? 'Jeda' : 'Putar';
  }

  // ---------- Urungkan / berkas ----------
  function restoreState(state) {
    stopPreview();
    clearPrimitives();
    (Array.isArray(state.layout) ? state.layout : []).forEach((d) => spawn(d.type, d, false));
    overrides.clear();
    Object.entries(state.overrides ?? {}).forEach(([key, value]) => overrides.set(key, value));
    applyOverrides();
    deselect();
    refreshProps();
    world.invalidateTargets?.();
  }

  function undo() {
    if (!history.length) return false;
    future.push(JSON.stringify(captureState()));
    restoreState(JSON.parse(history.pop()));
    save();
    updateTimelineUI();
    return true;
  }

  function redo() {
    if (!future.length) return false;
    history.push(JSON.stringify(captureState()));
    restoreState(JSON.parse(future.pop()));
    save();
    updateTimelineUI();
    return true;
  }

  function downloadJson(name, data) {
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = name;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1500);
  }

  // Ekspor berisi scene.json siap ganti (timeline ikut) + layout editor.
  function exportBundle() {
    const doc = JSON.parse(JSON.stringify(sceneDoc));
    doc.clips = doc.clips ?? {};
    for (const [name, tl] of Object.entries(timelines)) {
      if (!tl?.tracks?.length || !doc.scenes?.[name]) continue;
      doc.scenes[name].timeline = { duration: tl.duration, loop: tl.loop, tracks: tl.tracks };
    }
    downloadJson('sarang-theater.json', {
      _note: 'Ekspor editor teater Sarang. `scene` siap menggantikan theater/scene.json (timeline ikut); `layout`+`overrides` bisa diimpor ulang.',
      version: 2,
      exportedAt: new Date().toISOString(),
      scene: doc,
      layout: serializePrimitives(),
      overrides: Object.fromEntries(overrides),
    });
    return true;
  }

  function importBundle(text) {
    const data = JSON.parse(text);
    if (!data || typeof data !== 'object') return false;
    snapshot();
    let applied = false;
    if (Array.isArray(data.layout) || (data.overrides && typeof data.overrides === 'object')) {
      clearPrimitives();
      (Array.isArray(data.layout) ? data.layout : []).forEach((d) => spawn(d.type, d, false));
      overrides.clear();
      Object.entries(data.overrides ?? {}).forEach(([key, value]) => overrides.set(key, value));
      applyOverrides();
      applied = true;
    }
    const scenes = data.scene?.scenes ?? data.scenes;
    if (scenes && typeof scenes === 'object') {
      for (const [name, def] of Object.entries(scenes)) {
        if (!def?.timeline) continue;
        const src = def.timeline;
        timelines[name] = {
          duration: Number(src.duration) > 0 ? Number(src.duration) : 6,
          loop: ['once', 'loop', 'pingpong'].includes(src.loop) ? src.loop : 'loop',
          tracks: Array.isArray(src.tracks) ? src.tracks : [],
        };
        applied = true;
      }
      saveTimelines();
    }
    if (data.timelines && typeof data.timelines === 'object') {
      Object.assign(timelines, data.timelines);
      saveTimelines();
      applied = true;
    }
    if (applied) {
      save();
      playhead = 0;
      rebuildPreview(0);
    }
    return applied;
  }

  panel.addEventListener('click', (e) => {
    const t = e.target;
    if (!(t instanceof HTMLElement)) return;
    const btn = t.closest('button');
    if (!btn) return;
    const act = btn.getAttribute('data-act');
    const add = btn.getAttribute('data-add');
    const mode = btn.getAttribute('data-mode');
    if (act === 'panel') {
      setPanelCollapsed(!panel.classList.contains('collapsed'));
      audio.playClick();
    } else if (act === 'toggle') {
      editMode = !editMode;
      if (!editMode) deselect();
      else setPanelCollapsed(false);
      canvas.style.cursor = editMode ? 'crosshair' : '';
      world.setEditing?.(editMode);
      if (typeof onEditChange === 'function') onEditChange(editMode);
      updatePanel();
      audio.playClick();
    } else if (add) {
      spawn(add);
    } else if (act === 'delete') {
      removeSelected();
    } else if (act === 'undo') {
      undo();
      audio.playClick();
    } else if (act === 'redo') {
      redo();
      audio.playClick();
    } else if (act === 'export') {
      exportBundle();
      audio.playClick();
    } else if (act === 'import') {
      panel.querySelector('[data-import]')?.click();
    } else if (act === 'tl-play') {
      if (playing) {
        playing = false;
      } else {
        if (!preview) rebuildPreview(playhead);
        else preview.player.seek(playhead);
        playing = true;
      }
      updateTimelineUI();
      audio.playClick();
    } else if (act === 'tl-key') {
      saveKeyframe();
      audio.playClick();
    } else if (act === 'tl-clear') {
      clearKeyframes();
      audio.playClick();
    } else if (act === 'reset') {
      snapshot();
      stopPreview();
      clearPrimitives();
      overrides.clear();
      try { localStorage.removeItem(STORAGE_KEY); localStorage.removeItem(OVERRIDES_KEY); } catch {}
      refreshProps();
      audio.playClick();
    } else if (act === 'deselect') {
      deselect();
      audio.playClick();
    } else if (mode) {
      transformMode = mode;
      panel.querySelectorAll('[data-mode]').forEach((b) => b.classList.toggle('active', b === btn));
      audio.playClick();
    }
  });

  panel.querySelector('[data-tl-range]')?.addEventListener('input', (event) => {
    const tl = sceneTimeline();
    playhead = Math.max(0, Math.min(tl.duration, Number(event.target.value) || 0));
    playing = false;
    if (!preview) rebuildPreview(playhead);
    else preview.player.seek(playhead);
    updateTimelineUI();
  });

  panel.querySelector('[data-tl-duration]')?.addEventListener('change', (event) => {
    const value = Number(event.target.value);
    if (!Number.isFinite(value) || value <= 0) return;
    sceneTimeline().duration = Math.min(120, Math.max(0.1, value));
    saveTimelines();
    rebuildPreview(Math.min(playhead, sceneTimeline().duration));
  });

  panel.querySelector('[data-tl-loop]')?.addEventListener('change', (event) => {
    sceneTimeline().loop = event.target.value;
    saveTimelines();
    rebuildPreview(playhead);
  });

  panel.querySelector('[data-import]')?.addEventListener('change', async (event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    try {
      const ok = importBundle(await file.text());
      panel.querySelector('[data-info]').textContent = ok ? 'Impor berhasil.' : 'Berkas tidak dikenali.';
    } catch {
      panel.querySelector('[data-info]').textContent = 'Impor gagal: JSON tidak valid.';
    }
    event.target.value = '';
  });

  canvas.addEventListener('pointerdown', onPointerDown);
  window.addEventListener('pointermove', onPointerMove);
  window.addEventListener('pointerup', onPointerUp);
  window.addEventListener('keydown', onKeyDown);

  // Satu jam render untuk panggung dan editor: outline mengikuti objek
  // terpilih, sedangkan pratinjau timeline maju bersama adegan.
  world.onFrame?.((dt) => {
    if (editMode && selected) {
      const outline = selected.userData?.outline;
      if (outline) {
        outline.visible = isVisibleChain(selected);
        if (outline.visible) outline.update();
      }
    }
    if (!playing || !preview) return;
    preview.player.update(dt);
    playhead = preview.player.time;
    previewClock += dt;
    if (previewClock > 0.08) {
      previewClock = 0;
      updateTimelineUI();
    }
  });

  world.onScene?.(() => {
    discardPreview();
    playhead = 0;
    if (editMode) updateTimelineUI();
  });

  load();
  updatePanel();

  return {
    enterEdit() { editMode = true; world.setEditing?.(true); if (typeof onEditChange === 'function') onEditChange(true); setPanelCollapsed(false); updatePanel(); },
    exitEdit() { editMode = false; world.setEditing?.(false); if (typeof onEditChange === 'function') onEditChange(false); deselect(); stopPreview(); updatePanel(); },
    isEdit() { return editMode; },
    getLayout: serializePrimitives,
    getOverrides: () => Object.fromEntries(overrides),
    getTimelines: () => JSON.parse(JSON.stringify(timelines)),
    exportBundle,
    importBundle,
    undo,
    redo,
    targets,
    selectById,
  };
}
