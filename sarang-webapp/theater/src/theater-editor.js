import * as THREE from 'three';
import * as audio from './audio.js';

const STORAGE_KEY = 'sarang.theater.layout.v1';
const OVERRIDES_KEY = 'sarang.theater.overrides.v1';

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
  let dragOffset = new THREE.Vector3();
  let transformMode = 'move'; // move | rotate | scale
  let counter = 0;
  const objects = new Map(); // id -> Object3D (primitive buatan editor)
  const overrides = new Map(); // id -> posisi/rotasi/skala/visibilitas/warna

  // ---------- Identitas objek ----------
  // Id harus stabil antar-reload supaya editan objek bawaan panggung tetap
  // menempel. Objek tanpa nama memakai jalur indeks di pohon scene.
  function idOf(obj) {
    if (!obj.userData) obj.userData = {};
    if (obj.userData.editorId) return obj.userData.editorId;
    if (obj.userData.id) {
      obj.userData.editorId = String(obj.userData.id);
    } else {
      const parts = [];
      let cur = obj;
      while (cur && cur !== scene && cur.parent) {
        parts.unshift(cur.parent.children.indexOf(cur));
        cur = cur.parent;
      }
      obj.userData.editorId = `scene:${parts.join('.')}`;
    }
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
      const id = idOf(obj);
      if (!targets.has(id)) targets.set(id, obj);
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
    if (notify) { select(obj); save(); audio.playClick(); }
    return obj;
  }

  function removeSelected() {
    if (!selected) return;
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
      mark(selected);
      save();
    }
    dragMoved = false;
    dragStart = null;
  }

  function onKeyDown(e) {
    if (!editMode) return;
    const editingField = e.target instanceof HTMLElement && e.target.tagName === 'INPUT';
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
        <button type="button" data-act="reset">Reset</button>
        <button type="button" data-act="deselect">Batalkan pilihan</button>
      </div>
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
    } else if (act === 'reset') {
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

  canvas.addEventListener('pointerdown', onPointerDown);
  window.addEventListener('pointermove', onPointerMove);
  window.addEventListener('pointerup', onPointerUp);
  window.addEventListener('keydown', onKeyDown);

  // Outline tidak ikut disembunyikan oleh world saat adegan berganti; samakan
  // visibilitasnya dengan objek terpilih.
  setInterval(() => {
    if (!editMode || !selected) return;
    const outline = selected.userData?.outline;
    if (!outline) return;
    outline.visible = isVisibleChain(selected);
    if (outline.visible) outline.update();
  }, 250);

  load();
  updatePanel();

  return {
    enterEdit() { editMode = true; world.setEditing?.(true); if (typeof onEditChange === 'function') onEditChange(true); setPanelCollapsed(false); updatePanel(); },
    exitEdit() { editMode = false; world.setEditing?.(false); if (typeof onEditChange === 'function') onEditChange(false); deselect(); updatePanel(); },
    isEdit() { return editMode; },
    getLayout: serializePrimitives,
    getOverrides: () => Object.fromEntries(overrides),
    targets,
    selectById,
  };
}
