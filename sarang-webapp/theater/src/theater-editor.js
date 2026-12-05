import * as THREE from 'three';
import * as audio from './audio.js';

const STORAGE_KEY = 'sarang.theater.layout.v1';
const OVERRIDES_KEY = 'sarang.theater.overrides.v1';

const OBJECT_TYPES = {
  bottle: { label: 'Botol', make: () => new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.14, 0.42, 24), new THREE.MeshStandardMaterial({ color: 0x7dd3fc, metalness: 0.2, roughness: 0.35 })) },
  box: { label: 'Kotak', make: () => new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.3, 0.3), new THREE.MeshStandardMaterial({ color: 0xfbbf24, roughness: 0.6 })) },
  sphere: { label: 'Bola', make: () => new THREE.Mesh(new THREE.SphereGeometry(0.18, 24, 24), new THREE.MeshStandardMaterial({ color: 0x34d399, roughness: 0.4 })) },
  plane: { label: 'Bidang', make: () => new THREE.Mesh(new THREE.PlaneGeometry(0.6, 0.4), new THREE.MeshStandardMaterial({ color: 0xffffff, side: THREE.DoubleSide })) },
};

export function createTheaterEditor({ world, canvas, apiBase, channel }) {
  const scene = world.threeScene;
  const camera = world.camera3d;
  const renderer = world.renderer3d;
  const group = world.editorGroup;

  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  const ground = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);

  let editMode = false;
  let selected = null;
  let dragging = false;
  let dragOffset = new THREE.Vector3();
  let transformMode = 'move'; // move | rotate | scale
  const objects = new Map(); // id -> Object3D (primitives)
  const overrides = new Map(); // id -> override object

  // Stable id for any object
  function idOf(obj) {
    if (!obj.userData) obj.userData = {};
    if (!obj.userData.editorId) {
      obj.userData.editorId = obj.name || `obj-${Math.random().toString(36).slice(2, 9)}`;
    }
    return obj.userData.editorId;
  }

  function isEditable(obj) {
    if (!obj || obj === scene || obj === camera) return false;
    if (obj.isLight || obj.isCamera) return false;
    if (obj.userData && (obj.userData.isOutline || obj.userData.outline === obj)) return false;
    return true;
  }

  // ---------- Persistence ----------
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
  function serializeOverrides() {
    const out = {};
    overrides.forEach((v, k) => { out[k] = v; });
    // also capture current transforms of all scene children
    scene.children.forEach((o) => {
      if (o === group || o.isLight || o.isCamera) return;
      const id = idOf(o);
      out[id] = out[id] || {};
      out[id].position = [o.position.x, o.position.y, o.position.z];
      out[id].rotation = [o.rotation.x, o.rotation.y, o.rotation.z];
      out[id].scale = [o.scale.x, o.scale.y, o.scale.z];
      out[id].visible = o.visible;
    });
    return out;
  }
  function save() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(serializePrimitives()));
      localStorage.setItem(OVERRIDES_KEY, JSON.stringify(serializeOverrides()));
    } catch {}
    syncToServer();
    audio.playSuccess();
    refreshProps();
  }
  function load() {
    // primitives
    try {
      const data = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
      if (Array.isArray(data)) {
        clearPrimitives();
        data.forEach((d) => spawn(d.type, d, false));
      }
    } catch {}
    // overrides
    try {
      const data = JSON.parse(localStorage.getItem(OVERRIDES_KEY) || 'null');
      if (data && typeof data === 'object') {
        Object.keys(data).forEach((k) => { overrides.set(k, data[k]); });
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
    overrides.forEach((ov, id) => {
      // find object
      let target = null;
      scene.children.forEach((o) => { if (idOf(o) === id) target = o; });
      group.children.forEach((o) => { if (o.userData && o.userData.id === id) target = o; });
      if (!target) return;
      if (ov.position) target.position.set(ov.position[0], ov.position[1], ov.position[2]);
      if (ov.rotation) target.rotation.set(ov.rotation[0], ov.rotation[1], ov.rotation[2]);
      if (ov.scale) target.scale.set(ov.scale[0], ov.scale[1], ov.scale[2]);
      if (typeof ov.visible === 'boolean') target.visible = ov.visible;
      if (ov.color && target.material) { try { target.material.color.set(ov.color); } catch {} }
    });
  }
  async function syncToServer() {
    try {
      await fetch(`/control/state`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ channel: channel ?? 'live', state: { editorLayout: serializePrimitives(), editorOverrides: serializeOverrides(), updatedAt: Date.now() } }),
      });
    } catch {}
  }

  // ---------- Object management ----------
  let counter = 0;
  function spawn(type, data = {}, notify = true) {
    const factory = OBJECT_TYPES[type];
    if (!factory) return null;
    const obj = factory.make();
    obj.userData.id = data.id ?? `${type}-${++counter}`;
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
    // only remove primitives (objects in group with a type)
    if (o.parent === group && o.userData && o.userData.type) {
      if (o.userData.outline) group.remove(o.userData.outline);
      group.remove(o);
      objects.delete(o.userData.id);
      save();
      audio.playClick();
    } else {
      // hide non-removable
      o.visible = false;
      save();
      audio.playClick();
    }
  }

  // ---------- Selection / drag ----------
  function setPointer(e) {
    const rect = canvas.getBoundingClientRect();
    pointer.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
  }
  function select(obj) {
    if (selected && selected.userData && selected.userData.outline) selected.userData.outline.visible = false;
    selected = obj;
    if (obj && obj.userData && obj.userData.outline) obj.userData.outline.visible = true;
    // ensure outline exists for non-primitive
    if (obj && !obj.userData.outline && isEditable(obj)) {
      const outline = new THREE.BoxHelper(obj, 0xff00ff);
      outline.visible = true;
      outline.userData = outline.userData || {};
      outline.userData.isOutline = true;
      obj.userData.outline = outline;
      if (obj.parent) obj.parent.add(outline);
    } else if (obj && obj.userData && obj.userData.outline) {
      obj.userData.outline.visible = true;
    }
    refreshProps();
  }
  function deselect() {
    if (selected && selected.userData && selected.userData.outline) selected.userData.outline.visible = false;
    selected = null;
    refreshProps();
  }
  function onPointerDown(e) {
    if (!editMode) return;
    setPointer(e);
    raycaster.setFromCamera(pointer, camera);
    // collect candidates: primitives + scene children
    const candidates = [...group.children, ...scene.children].filter(isEditable);
    const hits = raycaster.intersectObjects(candidates, true);
    if (hits.length) {
      const root = findRoot(hits[0].object);
      if (root && isEditable(root)) {
        select(root);
        dragging = true;
        if (transformMode === 'move') {
          const pt = new THREE.Vector3();
          raycaster.ray.intersectPlane(ground, pt);
          dragOffset.copy(root.position).sub(pt);
        }
        canvas.setPointerCapture?.(e.pointerId);
        return;
      }
    }
    deselect();
  }
  function findRoot(obj) {
    let cur = obj;
    while (cur && cur.parent && cur.parent !== group && cur.parent !== scene) cur = cur.parent;
    return cur;
  }
  function onPointerMove(e) {
    if (!editMode || !dragging || !selected) return;
    setPointer(e);
    raycaster.setFromCamera(pointer, camera);
    if (transformMode === 'move') {
      const pt = new THREE.Vector3();
      if (raycaster.ray.intersectPlane(ground, pt)) {
        selected.position.x = pt.x + dragOffset.x;
        selected.position.z = pt.z + dragOffset.z;
        if (selected.userData.outline) selected.userData.outline.update();
        refreshProps();
      }
    }
  }
  function onPointerUp() {
    if (!dragging) return;
    dragging = false;
    save();
  }
  function onKeyDown(e) {
    if (!editMode) return;
    if ((e.key === 'Delete' || e.key === 'Backspace') && !(e.target && e.target.tagName === 'INPUT')) removeSelected();
    if (e.key === 'Escape') deselect();
    if (selected) {
      const step = e.shiftKey ? 0.1 : 0.01;
      let changed = false;
      if (e.key === 'ArrowLeft') { selected.position.x -= step; changed = true; }
      if (e.key === 'ArrowRight') { selected.position.x += step; changed = true; }
      if (e.key === 'ArrowUp') { selected.position.z -= step; changed = true; }
      if (e.key === 'ArrowDown') { selected.position.z += step; changed = true; }
      if (changed) { if (selected.userData.outline) selected.userData.outline.update(); refreshProps(); save(); }
    }
  }

  // ---------- UI panel ----------
  // Panel dibuat ramah ponsel: ringkas, bisa dilipat, tombol besar, dan
  // menempel di bawah layar agar panggung tetap terlihat saat mengedit.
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
        <button type="button" data-act="save" class="primary">Simpan</button>
        <button type="button" data-act="load">Muat</button>
        <button type="button" data-act="reset">Reset</button>
        <button type="button" data-act="exit">Keluar Edit</button>
      </div>
      <div data-info class="te-info">Tidak ada yang dipilih</div>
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
    panel.querySelector('[data-info]').textContent = `Dipilih: ${idOf(selected)} (${selected.userData?.type ?? selected.type ?? 'object'})`;
    const fields = [
      { key: 'px', label: 'X', get: () => selected.position.x, set: (v) => { selected.position.x = v; } },
      { key: 'py', label: 'Y', get: () => selected.position.y, set: (v) => { selected.position.y = v; } },
      { key: 'pz', label: 'Z', get: () => selected.position.z, set: (v) => { selected.position.z = v; } },
      { key: 'rx', label: 'Rot X', get: () => selected.rotation.x, set: (v) => { selected.rotation.x = v; } },
      { key: 'ry', label: 'Rot Y', get: () => selected.rotation.y, set: (v) => { selected.rotation.y = v; } },
      { key: 'rz', label: 'Rot Z', get: () => selected.rotation.z, set: (v) => { selected.rotation.z = v; } },
      { key: 'sx', label: 'Skala X', get: () => selected.scale.x, set: (v) => { selected.scale.x = v; } },
      { key: 'sy', label: 'Skala Y', get: () => selected.scale.y, set: (v) => { selected.scale.y = v; } },
      { key: 'sz', label: 'Skala Z', get: () => selected.scale.z, set: (v) => { selected.scale.z = v; } },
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
        if (Number.isFinite(v)) { f.set(v); if (selected.userData.outline) selected.userData.outline.update(); save(); }
      });
      row.append(lbl, inp);
      propsHost.append(row);
    });
    // color
    if (selected.material && selected.material.color) {
      const row = document.createElement('div');
      row.className = 'te-prop';
      const lbl = document.createElement('label');
      lbl.textContent = 'Warna';
      const inp = document.createElement('input');
      inp.type = 'color';
      inp.value = '#' + selected.material.color.getHexString();
      inp.addEventListener('change', () => { selected.material.color.set(inp.value); selected.userData.color = inp.value; save(); });
      row.append(lbl, inp);
      propsHost.append(row);
    }
    // visibility
    const visRow = document.createElement('div');
    visRow.className = 'te-prop te-check';
    const visLbl = document.createElement('label');
    visLbl.textContent = 'Terlihat';
    const visCb = document.createElement('input');
    visCb.type = 'checkbox';
    visCb.checked = selected.visible;
    visCb.addEventListener('change', () => { selected.visible = visCb.checked; save(); });
    visRow.append(visLbl, visCb);
    propsHost.append(visRow);
  }

  function updatePanel() {
    const tools = panel.querySelector('[data-section="tools"]');
    const toggle = panel.querySelector('[data-act="toggle"]');
    tools.hidden = !editMode;
    toggle.textContent = editMode ? 'Mode Edit Aktif · ketuk untuk selesai' : 'Masuk Mode Edit';
    toggle.classList.toggle('primary', !editMode);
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
    } else if (act === 'toggle' || act === 'exit') {
      editMode = !editMode;
      if (!editMode) deselect();
      if (editMode) setPanelCollapsed(false);
      canvas.style.cursor = editMode ? 'crosshair' : '';
      updatePanel();
      audio.playClick();
    } else if (add) {
      spawn(add);
    } else if (act === 'delete') {
      removeSelected();
    } else if (act === 'save') {
      save();
    } else if (act === 'load') {
      load();
    } else if (act === 'reset') {
      clearPrimitives();
      overrides.clear();
      try { localStorage.removeItem(STORAGE_KEY); localStorage.removeItem(OVERRIDES_KEY); } catch {}
      save();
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

  load();
  updatePanel();
  syncToServer();

  return {
    enterEdit() { editMode = true; setPanelCollapsed(false); updatePanel(); },
    exitEdit() { editMode = false; deselect(); updatePanel(); },
    isEdit() { return editMode; },
    getLayout: serializePrimitives,
    getOverrides: serializeOverrides,
  };
}
