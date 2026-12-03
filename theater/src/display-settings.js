import * as THREE from 'three';

export const DISPLAY_SETTINGS_KEY = 'sarang.theater.settings.v1';

export function applyDisplaySettings(world, settings) {
  if (!settings || typeof settings !== 'object') return;
  const scene = world?.threeScene;
  const camera = world?.camera3d;

  if (settings.camera) {
    const c = settings.camera;
    if (Array.isArray(c.position) && camera) camera.position.set(c.position[0], c.position[1], c.position[2]);
    if (typeof c.fov === 'number' && camera) { camera.fov = c.fov; camera.updateProjectionMatrix?.(); }
  }

  if (settings.background) {
    const b = settings.background;
    if (b.color && scene) { try { scene.background = new THREE.Color(b.color); } catch {} }
    if (b.imageUrl && scene) {
      try {
        const tl = new THREE.TextureLoader();
        if (/^https?:/i.test(b.imageUrl)) tl.setCrossOrigin('anonymous');
        tl.load(b.imageUrl, (tex) => { tex.colorSpace = 'srgb'; scene.background = tex; });
      } catch {}
    }
  }

  if (typeof settings.bannerText === 'string') {
    try { const el = document.querySelector('[data-engagement-text]'); if (el) el.textContent = settings.bannerText; } catch {}
  }

  if (settings.lighting) {
    const l = settings.lighting;
    scene?.traverse?.((o) => {
      if (o.isAmbientLight && typeof l.ambient === 'number') o.intensity = l.ambient;
      if (o.isDirectionalLight && typeof l.directional === 'number') o.intensity = l.directional;
      if (o.isAmbientLight && l.ambientColor) { try { o.color.set(l.ambientColor); } catch {} }
      if (o.isDirectionalLight && l.directionalColor) { try { o.color.set(l.directionalColor); } catch {} }
    });
  }

  if (typeof settings.wordmark === 'string') {
    try { const el = document.querySelector('[data-pqo-brand]'); if (el) el.textContent = settings.wordmark; } catch {}
  }
  if (typeof settings.subtitle === 'string') {
    try { const el = document.querySelector('[data-pqo-subtitle]'); if (el) el.textContent = settings.subtitle; } catch {}
  }

  if (typeof settings.bottleAssetUrl === 'string' && settings.bottleAssetUrl) {
    try { world?.setBottleAsset?.({ url: settings.bottleAssetUrl }); } catch {}
  }

  if (typeof settings.scene === 'string' && settings.scene) {
    try { world?.setScene?.(settings.scene, {}); } catch {}
  }

  if (settings.overlays && typeof settings.overlays === 'object') {
    const map = { engagement: '.engagement-banner', coin: '#coin-goal', live: '#live-indicator', status: '#controls' };
    Object.keys(map).forEach((k) => {
      const el = document.querySelector(map[k]);
      if (el && typeof settings.overlays[k] === 'boolean') el.style.display = settings.overlays[k] ? '' : 'none';
    });
  }

  if (settings.product && typeof settings.product === 'object') {
    const p = settings.product;
    try { world?.setProduct?.({ name: p.name ?? 'Produk', price: p.price, detail: p.notes, cta: p.cta }, p.variant ?? 'EDP', []); } catch {}
    try { const el = document.querySelector('[data-cta]'); if (el && p.cta) el.textContent = `DM ${p.cta}`; } catch {}
  }
}

