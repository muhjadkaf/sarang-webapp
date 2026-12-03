import * as THREE from 'three';
import * as audio from './audio.js';
import { DISPLAY_SETTINGS_KEY, applyDisplaySettings } from './display-settings.js';

const STORAGE_KEY = 'sarang.theater.layout.v1';
const OVERRIDES_KEY = 'sarang.theater.overrides.v1';
const SETTINGS_KEY = DISPLAY_SETTINGS_KEY;

const OBJECT_TYPES = {
  bottle: { label: 'Botol', make: () => new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.14, 0.42, 24), new THREE.MeshStandardMaterial({ color: 0x7dd3fc, metalness: 0.2, roughness: 0.35 })) },
  box: { label: 'Kotak', make: () => new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.3, 0.3), new THREE.MeshStandardMaterial({ color: 0xfbbf24, roughness: 0.6 })) },
  sphere: { label: 'Bola', make: () => new THREE.Mesh(new THREE.SphereGeometry(0.18, 24, 24), new THREE.MeshStandardMaterial({ color: 0x34d399, roughness: 0.4 })) },
  plane: { label: 'Bidang', make: () => new THREE.Mesh(new THREE.PlaneGeometry(0.6, 0.4), new THREE.MeshStandardMaterial({ color: 0xffffff, side: THREE.DoubleSide })) },
};

export function createTheaterEditor({ world, canvas, apiBase, channel, bus }) {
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
  let editorSettings = {};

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
      localStorage.setItem(SETTINGS_KEY, JSON.stringify(editorSettings));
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
    // settings
    try {
      const data = JSON.parse(localStorage.getItem(SETTINGS_KEY) || 'null');
      if (data && typeof data === 'object') applySettings(data);
    } catch {}
  }
  async function loadFromServer() {
    try {
      const res = await fetch(`/control/state?channel=${encodeURIComponent(channel ?? 'live')}`);
      if (!res.ok) return;
      const payload = await res.json();
      const state = (payload && (payload.state ?? payload)) || {};
      if (Array.isArray(state.editorLayout)) {
        clearPrimitives();
        state.editorLayout.forEach((d) => spawn(d.type, d, false));
      }
      if (state.editorOverrides && typeof state.editorOverrides === 'object') {
        overrides.clear();
        Object.keys(state.editorOverrides).forEach((k) => { overrides.set(k, state.editorOverrides[k]); });
        applyOverrides();
      }
      if (state.editorSettings && typeof state.editorSettings === 'object') {
        applySettings(state.editorSettings);
      }
    } catch {}
    refreshProps();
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
  function applySettings(s) {
    if (s && typeof s === 'object') editorSettings = { ...editorSettings, ...s };
    syncPanelFromSettings(editorSettings);
    applyDisplaySettings(world, editorSettings);
  }
  function syncPanelFromSettings(s) {
    if (!s || typeof s !== 'object') return;
    const put = (selector, value) => {
      const el = panel.querySelector(selector);
      if (el && value !== undefined && value !== null) el.value = String(value);
    };
    if (s.camera) {
      if (Array.isArray(s.camera.position)) {
        put('[data-cam="x"]', s.camera.position[0]);
        put('[data-cam="y"]', s.camera.position[1]);
        put('[data-cam="z"]', s.camera.position[2]);
      }
      put('[data-cam="fov"]', s.camera.fov);
    }
    if (s.background) {
      put('[data-bg]', s.background.color);
      put('[data-bgimg]', s.background.imageUrl);
    }
    put('[data-banner]', s.bannerText);
    if (s.lighting) {
      put('[data-ambient]', s.lighting.ambient);
      put('[data-dir]', s.lighting.directional);
    }
    put('[data-wordmark]', s.wordmark);
    put('[data-subtitle]', s.subtitle);
    put('[data-scene]', s.scene);
    put('[data-bottleasset]', s.bottleAssetUrl);
    const autoplay = panel.querySelector('[data-autoplay]');
    if (autoplay && typeof s.autoplay === 'boolean') autoplay.checked = s.autoplay;
    if (s.overlays && typeof s.overlays === 'object') {
      panel.querySelectorAll('[data-overlay]').forEach((cb) => {
        const key = cb.getAttribute('data-overlay');
        if (key && typeof s.overlays[key] === 'boolean') cb.checked = s.overlays[key];
      });
    }
    if (s.profile) put('[data-profile]', s.profile);
    if (s.product && typeof s.product === 'object') {
      put('[data-prod-name]', s.product.name);
      put('[data-prod-price]', s.product.price);
      put('[data-prod-cta]', s.product.cta);
      put('[data-prod-image]', s.product.image ?? s.product.imageUrl ?? s.product.modelUrl);
      put('[data-prod-notes]', s.product.notes);
    }
  }
  function saveSettings() {
    try { localStorage.setItem(SETTINGS_KEY, JSON.stringify(editorSettings)); } catch {}
    syncToServer();
  }
  let syncTimer = null;
  let syncQueue = Promise.resolve();
  function syncToServer() {
    // Debounce rapid checkbox/scene changes and serialize writes so an older
    // request can never land after a newer one and restore a stale toggle.
    clearTimeout(syncTimer);
    syncTimer = setTimeout(() => {
      const payload = JSON.stringify({ channel: channel ?? 'live', state: { editorLayout: serializePrimitives(), editorOverrides: serializeOverrides(), editorSettings, updatedAt: Date.now() } });
      syncQueue = syncQueue.then(async () => {
        try {
          await fetch(`/control/state`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: payload,
          });
        } catch {}
      });
    }, 220);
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
  const panel = document.createElement('div');
  panel.id = 'theater-editor-panel';
  panel.style.cssText = 'position:fixed;right:12px;top:12px;z-index:40;background:rgba(8,17,20,.9);color:#e6f4f1;padding:12px;border-radius:10px;font:12px/1.4 system-ui,sans-serif;min-width:260px;max-height:90vh;overflow:auto;backdrop-filter:blur(6px);';
  panel.innerHTML = `
    <div style="font-weight:700;margin-bottom:8px;">Editor Teater</div>
    <button data-act="toggle" style="width:100%;margin-bottom:6px;">Masuk Mode Edit</button>
    <div data-section="tools" style="display:none;">
      <div style="margin:6px 0 4px;opacity:.7;">Mode transform</div>
      <div style="display:flex;gap:4px;margin-bottom:6px;">
        <button data-mode="move">Pindah</button>
        <button data-mode="rotate">Putar</button>
        <button data-mode="scale">Skala</button>
      </div>
      <div style="margin:6px 0 4px;opacity:.7;">Tambah objek</div>
      <div style="display:flex;gap:4px;flex-wrap:wrap;margin-bottom:6px;">
        ${Object.keys(OBJECT_TYPES).map((k) => `<button data-add="${k}">${OBJECT_TYPES[k].label}</button>`).join('')}
      </div>
      <div style="margin:6px 0 4px;opacity:.7;">Objek terpilih</div>
      <div data-props style="margin-bottom:6px;"></div>
      <div style="margin:6px 0 4px;opacity:.7;">Display (kamera, latar, banner)</div>
      <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:4px;margin-bottom:6px;">
        <input data-cam="x" type="number" step="0.1" placeholder="Cam X" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-cam="y" type="number" step="0.1" placeholder="Cam Y" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-cam="z" type="number" step="0.1" placeholder="Cam Z" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-cam="fov" type="number" step="1" placeholder="FOV" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      </div>
      <div style="display:flex;gap:4px;margin-bottom:6px;">
        <input data-bg type="color" title="Warna latar" style="flex:0 0 40px;height:24px;border:none;background:transparent;">
        <input data-bgimg type="text" placeholder="URL gambar latar (opsional)" style="flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      </div>
      <input data-banner type="text" placeholder="Teks banner (kosong = default)" style="width:100%;margin-bottom:6px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      <div style="margin:6px 0 4px;opacity:.7;">Lanjutan (cahaya, teks, animasi, aset)</div>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:4px;margin-bottom:6px;">
        <input data-ambient type="number" step="0.1" placeholder="Ambient" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-dir type="number" step="0.1" placeholder="Directional" style="padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      </div>
      <div style="display:flex;gap:4px;margin-bottom:6px;">
        <input data-wordmark type="text" placeholder="Wordmark" style="flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-subtitle type="text" placeholder="Subtitle" style="flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      </div>
      <select data-scene style="width:100%;margin-bottom:6px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <option value="">Pilih scene...</option>
        <option value="boot">boot</option><option value="scan">scan</option><option value="mix">mix</option><option value="analyze">analyze</option><option value="result">result</option><option value="racks">racks</option><option value="bottle">bottle</option><option value="process">process</option><option value="premium">premium</option><option value="inject">inject</option><option value="shake">shake</option>
      </select>
      <input data-bottleasset type="text" placeholder="URL aset botol (glb)" style="width:100%;margin-bottom:6px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      <label style="display:flex;align-items:center;gap:6px;margin-bottom:6px;font-size:11px;opacity:.8;"><input data-autoplay type="checkbox"> Auto sequence</label>
      <div style="margin:6px 0 4px;opacity:.7;">Overlay (tampil/sembunyi)</div>
      <div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:6px;">
        <label style="font-size:11px;"><input data-overlay="engagement" type="checkbox" checked> Engagement</label>
        <label style="font-size:11px;"><input data-overlay="coin" type="checkbox" checked> Coin board</label>
        <label style="font-size:11px;"><input data-overlay="live" type="checkbox" checked> Live badge</label>
        <label style="font-size:11px;"><input data-overlay="status" type="checkbox" checked> Status panel</label>
      </div>
      <div style="margin:6px 0 4px;opacity:.7;">Profil animasi (template)</div>
      <select data-profile style="width:100%;margin-bottom:6px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <option value="premium-showcase">Premium Showcase</option>
        <option value="fast-scan">Fast Scan</option>
        <option value="process-sop">SOP Proses</option>
        <option value="bottle-focus">Fokus Botol</option>
        <option value="racks-overview">Rak Semua Botol</option>
      </select>
      <div style="margin:6px 0 4px;opacity:.7;">Produk tampil</div>
      <input data-prod-name type="text" placeholder="Nama produk" style="width:100%;margin-bottom:4px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      <div style="display:flex;gap:4px;margin-bottom:4px;">
        <input data-prod-price type="number" step="1" placeholder="Harga" style="flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
        <input data-prod-cta type="text" placeholder="CTA" style="flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      </div>
      <input data-prod-image type="text" placeholder="URL gambar/model produk" style="width:100%;margin-bottom:4px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      <input data-prod-notes type="text" placeholder="Catatan/notes" style="width:100%;margin-bottom:6px;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;">
      <div style="margin:6px 0 4px;opacity:.7;">Aksi</div>
      <div style="display:flex;gap:4px;flex-wrap:wrap;margin-bottom:6px;">
        <button data-act="delete">Hapus/Sembunyikan</button>
        <button data-act="save">Simpan</button>
        <button data-act="load">Muat</button>
        <button data-act="reset">Reset</button>
        <button data-act="exit">Keluar Edit</button>
      </div>
      <div data-info style="opacity:.7;font-size:11px;">Tidak ada yang dipilih</div>
    </div>
  `;
  document.body.appendChild(panel);

  const propsHost = panel.querySelector('[data-props]');
  function refreshProps() {
    propsHost.replaceChildren();
    if (!selected) {
      panel.querySelector('[data-info]').textContent = 'Tidak ada yang dipilih';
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
      row.style.cssText = 'display:flex;align-items:center;gap:4px;margin:2px 0;';
      const lbl = document.createElement('label');
      lbl.textContent = f.label;
      lbl.style.cssText = 'width:52px;font-size:11px;opacity:.8;';
      const inp = document.createElement('input');
      inp.type = 'number';
      inp.step = '0.01';
      inp.value = Number(f.get()).toFixed(3);
      inp.style.cssText = 'flex:1;padding:2px 4px;border-radius:4px;border:1px solid #2a3a3f;background:#0b1418;color:#e6f4f1;';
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
      row.style.cssText = 'display:flex;align-items:center;gap:4px;margin:2px 0;';
      const lbl = document.createElement('label');
      lbl.textContent = 'Warna';
      lbl.style.cssText = 'width:52px;font-size:11px;opacity:.8;';
      const inp = document.createElement('input');
      inp.type = 'color';
      inp.value = '#' + selected.material.color.getHexString();
      inp.addEventListener('change', () => { selected.material.color.set(inp.value); selected.userData.color = inp.value; save(); });
      row.append(lbl, inp);
      propsHost.append(row);
    }
    // visibility
    const visRow = document.createElement('div');
    visRow.style.cssText = 'display:flex;align-items:center;gap:4px;margin:2px 0;';
    const visLbl = document.createElement('label');
    visLbl.textContent = 'Terlihat';
    visLbl.style.cssText = 'width:52px;font-size:11px;opacity:.8;';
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
    tools.style.display = editMode ? 'block' : 'none';
    toggle.textContent = editMode ? 'Mode Edit Aktif' : 'Masuk Mode Edit';
    refreshProps();
  }

  panel.addEventListener('click', (e) => {
    const t = e.target;
    if (!(t instanceof HTMLElement)) return;
    const act = t.getAttribute('data-act');
    const add = t.getAttribute('data-add');
    const mode = t.getAttribute('data-mode');
    if (act === 'toggle' || act === 'exit') {
      editMode = !editMode;
      if (!editMode) deselect();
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
      loadFromServer();
    } else if (act === 'reset') {
      clearPrimitives();
      overrides.clear();
      try { localStorage.removeItem(STORAGE_KEY); localStorage.removeItem(OVERRIDES_KEY); } catch {}
      save();
    } else if (mode) {
      transformMode = mode;
      audio.playClick();
    }
  });

  // Display controls listeners
  function updateCameraFromInputs() {
    const get = (k) => panel.querySelector(`[data-cam="${k}"]`);
    const x = Number(get('x')?.value); const y = Number(get('y')?.value); const z = Number(get('z')?.value); const fov = Number(get('fov')?.value);
    editorSettings.camera = editorSettings.camera || {};
    if (Number.isFinite(x)) { editorSettings.camera.position = [x, Number.isFinite(y)?y:(editorSettings.camera.position?.[1]??camera.position.y), Number.isFinite(z)?z:(editorSettings.camera.position?.[2]??camera.position.z)]; }
    if (Number.isFinite(fov)) editorSettings.camera.fov = fov;
    applySettings({ camera: editorSettings.camera });
    saveSettings();
  }
  ['x','y','z','fov'].forEach((k) => {
    const el = panel.querySelector(`[data-cam="${k}"]`);
    if (el) el.addEventListener('change', updateCameraFromInputs);
  });
  const bgEl = panel.querySelector('[data-bg]');
  const bgImgEl = panel.querySelector('[data-bgimg]');
  const bannerEl = panel.querySelector('[data-banner]');
  if (bgEl) bgEl.addEventListener('change', () => {
    editorSettings.background = editorSettings.background || {};
    editorSettings.background.color = bgEl.value;
    applySettings({ background: editorSettings.background });
    saveSettings();
  });
  if (bgImgEl) bgImgEl.addEventListener('change', () => {
    editorSettings.background = editorSettings.background || {};
    editorSettings.background.imageUrl = bgImgEl.value.trim();
    applySettings({ background: editorSettings.background });
    saveSettings();
  });
  if (bannerEl) bannerEl.addEventListener('change', () => {
    editorSettings.bannerText = bannerEl.value;
    applySettings({ bannerText: editorSettings.bannerText });
    saveSettings();
  });
  const profileEl = panel.querySelector('[data-profile]');
  if (profileEl) profileEl.addEventListener('change', () => {
    editorSettings.profile = profileEl.value;
    try { bus?.sendCommand?.('profile', { profile: profileEl.value }); } catch {}
    saveSettings();
  });

  // Advanced display listeners
  const ambientEl = panel.querySelector('[data-ambient]');
  const dirEl = panel.querySelector('[data-dir]');
  const wordmarkEl = panel.querySelector('[data-wordmark]');
  const subtitleEl = panel.querySelector('[data-subtitle]');
  const sceneEl = panel.querySelector('[data-scene]');
  const bottleAssetEl = panel.querySelector('[data-bottleasset]');
  const autoplayEl = panel.querySelector('[data-autoplay]');
  function saveAdv() {
    editorSettings.lighting = editorSettings.lighting || {};
    if (ambientEl && ambientEl.value !== '') editorSettings.lighting.ambient = Number(ambientEl.value);
    if (dirEl && dirEl.value !== '') editorSettings.lighting.directional = Number(dirEl.value);
    if (wordmarkEl) editorSettings.wordmark = wordmarkEl.value;
    if (subtitleEl) editorSettings.subtitle = subtitleEl.value;
    if (sceneEl && sceneEl.value) editorSettings.scene = sceneEl.value;
    if (bottleAssetEl) editorSettings.bottleAssetUrl = bottleAssetEl.value.trim();
    if (autoplayEl) editorSettings.autoplay = autoplayEl.checked;
    // overlays
    editorSettings.overlays = editorSettings.overlays || {};
    panel.querySelectorAll('[data-overlay]').forEach((cb) => {
      const k = cb.getAttribute('data-overlay');
      if (k) editorSettings.overlays[k] = cb.checked;
    });
    // product
    editorSettings.product = {
      name: panel.querySelector('[data-prod-name]')?.value ?? '',
      price: Number(panel.querySelector('[data-prod-price]')?.value || 0),
      cta: panel.querySelector('[data-prod-cta]')?.value ?? '',
      image: panel.querySelector('[data-prod-image]')?.value ?? '',
      notes: panel.querySelector('[data-prod-notes]')?.value ?? '',
    };
    applySettings(editorSettings);
    saveSettings();
  }
  [ambientEl, dirEl, wordmarkEl, subtitleEl, sceneEl, bottleAssetEl].forEach((el) => { if (el) el.addEventListener('change', saveAdv); });
  if (autoplayEl) autoplayEl.addEventListener('change', saveAdv);
  panel.querySelectorAll('[data-overlay]').forEach((cb) => cb.addEventListener('change', saveAdv));
  ['data-prod-name','data-prod-price','data-prod-cta','data-prod-image','data-prod-notes'].forEach((sel) => {
    const el = panel.querySelector(`[${sel}]`);
    if (el) el.addEventListener('change', saveAdv);
  });
  panel.querySelectorAll('[data-anim]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const act = btn.getAttribute('data-anim');
      const clip = panel.querySelector('[data-clip]')?.value?.trim();
      try {
        if (act === 'play') { if (clip) world.playClip?.({ name: clip }); else world.playClip?.({}); }
        if (act === 'pause') world.stopClips?.();
        if (act === 'stop') world.stopClips?.();
      } catch {}
      audio.playClick();
    });
  });

  canvas.addEventListener('pointerdown', onPointerDown);
  window.addEventListener('pointermove', onPointerMove);
  window.addEventListener('pointerup', onPointerUp);
  window.addEventListener('keydown', onKeyDown);

  load();
  loadFromServer();
  updatePanel();
  syncToServer();

  return {
    enterEdit() { editMode = true; updatePanel(); },
    exitEdit() { editMode = false; deselect(); updatePanel(); },
    isEdit() { return editMode; },
    getLayout: serializePrimitives,
    getOverrides: serializeOverrides,
  };
}
