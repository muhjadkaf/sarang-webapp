/**
 * Mesin timeline teater.
 *
 * Adegan di `scene.json` boleh punya `timeline` (atau memakai klip bersama di
 * `clips`) berisi track keyframe. Track menunjuk objek lewat id stabil
 * (`hero`, `racks.filled`, `mixer`, nama objek, atau id editor) dan properti
 * yang boleh dianimasikan: position/rotation/scale (vec3 atau per-sumbu),
 * visible, opacity, dan emissiveIntensity.
 *
 * Semua fungsi murni kecuali `createTimelinePlayer` yang menulis ke objek
 * Three.js, sehingga adegan baru/potongan animasi baru cukup menambah data.
 */

const EASING_FNS = {
  linear: (t) => t,
  easeIn: (t) => t * t * t,
  easeOut: (t) => 1 - (1 - t) ** 3,
  easeInOut: (t) => (t < 0.5 ? 4 * t * t * t : 1 - ((-2 * t + 2) ** 3) / 2),
  smooth: (t) => t * t * (3 - 2 * t),
  // Nilai ditahan sampai kunci berikutnya (cocok untuk animasi bertahap).
  hold: () => 0,
};

export const EASING_NAMES = Object.freeze(Object.keys(EASING_FNS));

export function resolveEasing(name) {
  return EASING_FNS[name] ?? EASING_FNS.linear;
}

const LOOP_MODES = new Set(['once', 'loop', 'pingpong']);
const VEC3_KEYS = new Set(['position', 'rotation', 'scale']);
const SCALAR_KEYS = new Set(['opacity', 'emissiveIntensity', 'metalness', 'roughness']);

function normalizeKey(key) {
  if (Array.isArray(key)) return { t: Number(key[0]) || 0, v: key[1], ease: key[2] };
  if (!key || typeof key !== 'object') return null;
  return { t: Number(key.t) || 0, v: key.v, ease: key.ease };
}

function normalizeTrack(track) {
  if (!track || typeof track !== 'object') return null;
  const id = track.id ?? track.target;
  const property = track.property ?? track.prop;
  if (!id || !property) return null;
  const keys = (Array.isArray(track.keys) ? track.keys : [])
    .map(normalizeKey)
    .filter((k) => k && k.v !== undefined)
    .sort((a, b) => a.t - b.t);
  if (!keys.length) return null;
  return {
    id: String(id),
    property: String(property),
    keys,
    ease: typeof track.ease === 'string' ? track.ease : null,
  };
}

/**
 * Satukan klip bersama (`use`) dengan track inline menjadi satu timeline siap
 * main. `duration` eksplisit dipakai bila ada; kalau tidak, dihitung dari kunci
 * terakhir.
 */
export function normalizeTimeline(raw, clips = {}) {
  if (!raw || typeof raw !== 'object') return null;
  const used = (Array.isArray(raw.use) ? raw.use : [])
    .map((name) => (clips ? clips[name] : null))
    .filter(Boolean);
  const tracks = [
    ...used.flatMap((clip) => (Array.isArray(clip.tracks) ? clip.tracks : [])),
    ...(Array.isArray(raw.tracks) ? raw.tracks : []),
  ].map(normalizeTrack).filter(Boolean);
  if (!tracks.length) return null;

  let end = 0;
  for (const track of tracks) end = Math.max(end, track.keys[track.keys.length - 1].t);
  const explicit = Number(raw.duration);
  const duration = Number.isFinite(explicit) && explicit > 0 ? explicit : Math.max(end, 0.001);
  return {
    name: typeof raw.name === 'string' ? raw.name : null,
    duration,
    delay: Math.max(0, Number(raw.delay) || 0),
    loop: LOOP_MODES.has(raw.loop) ? raw.loop : 'once',
    speed: Number.isFinite(Number(raw.speed)) && Number(raw.speed) > 0 ? Number(raw.speed) : 1,
    tracks: tracks.map((track) => ({ ...track, ease: track.ease ?? raw.ease ?? 'linear' })),
  };
}

/** Nilai satu track pada waktu `t` (detik). */
export function sampleTrack(track, t) {
  const keys = track?.keys;
  if (!keys?.length) return undefined;
  if (t <= keys[0].t) return keys[0].v;
  const last = keys[keys.length - 1];
  if (t >= last.t) return last.v;
  let index = 1;
  while (index < keys.length && keys[index].t < t) index += 1;
  const from = keys[index - 1];
  const to = keys[index];
  const span = to.t - from.t;
  const raw = span > 0 ? (t - from.t) / span : 1;
  if (typeof from.v === 'boolean' || typeof to.v === 'boolean') return raw < 1 ? from.v : to.v;
  const k = resolveEasing(to.ease ?? track.ease)(raw);
  if (Array.isArray(from.v) && Array.isArray(to.v)) {
    return from.v.map((v, axis) => {
      const next = to.v[axis];
      return Number.isFinite(next) ? v + (next - v) * k : v;
    });
  }
  if (!Number.isFinite(from.v) || !Number.isFinite(to.v)) return raw < 1 ? from.v : to.v;
  return from.v + (to.v - from.v) * k;
}

/** Aksesor properti: mengubah track data menjadi get/set pada objek Three.js. */
function makeAccessor(property) {
  const parts = String(property).split('.').filter(Boolean);
  if (parts[0] === 'material') parts.shift();
  if (parts.length === 1) {
    const key = parts[0];
    if (VEC3_KEYS.has(key)) {
      return {
        set(obj, value) {
          if (Array.isArray(value)) obj[key].set(value[0] ?? 0, value[1] ?? 0, value[2] ?? 0);
          else if (Number.isFinite(value)) obj[key].setScalar(value);
          else if (value && typeof value === 'object') obj[key].set(value.x ?? 0, value.y ?? 0, value.z ?? 0);
        },
      };
    }
    if (key === 'visible') return { set: (obj, value) => { obj.visible = Boolean(value); } };
    if (SCALAR_KEYS.has(key)) {
      return {
        set(obj, value) {
          const material = Array.isArray(obj.material) ? obj.material[0] : obj.material;
          if (material && Number.isFinite(value)) material[key] = value;
        },
      };
    }
    return null;
  }
  if (parts.length === 2) {
    const [key, axis] = parts;
    if (VEC3_KEYS.has(key) && 'xyz'.includes(axis)) {
      return { set: (obj, value) => { if (Number.isFinite(value)) obj[key][axis] = value; } };
    }
  }
  return null;
}

/**
 * Pemutar timeline untuk satu adegan. Bila track tidak menemukan objeknya
 * (mis. id lama), track itu dilewati tanpa mengganggu track lain.
 */
export function createTimelinePlayer({ timeline, resolveTarget, onFinish } = {}) {
  let bound = null;

  // Target diikat malas: objek yang baru dibuat setelah adegan mulai (mis.
  // properti dari editor) tetap ikut beranimasi pada frame pertama.
  function ensureBound() {
    if (bound) return bound;
    bound = [];
    if (timeline) {
      for (const track of timeline.tracks) {
        const target = resolveTarget?.(track.id);
        const access = makeAccessor(track.property);
        if (target && access) bound.push({ track, target, access });
      }
    }
    if (bound.length) apply(0);
    return bound;
  }

  const duration = timeline?.duration ?? 0;
  let time = 0;
  let direction = 1;
  let finished = false;
  let playing = true;

  function apply(t) {
    for (const entry of bound ?? []) {
      const value = sampleTrack(entry.track, t);
      if (value === undefined) continue;
      try { entry.access.set(entry.target, value); } catch { /* properti tak cocok */ }
    }
  }

  function seek(t) {
    ensureBound();
    const next = Number(t);
    if (!Number.isFinite(next)) return time;
    time = duration > 0 ? Math.min(duration, Math.max(0, next)) : 0;
    apply(time);
    return time;
  }

  function update(dt) {
    if (!timeline || !ensureBound().length || finished || !playing || !(dt > 0)) return;
    time += dt * (timeline.speed ?? 1) * direction;
    if (timeline.loop === 'once') {
      if (time >= duration) {
        time = duration;
        finished = true;
        apply(time);
        try { onFinish?.(); } catch {}
      } else {
        apply(time);
      }
    } else if (timeline.loop === 'pingpong') {
      if (time > duration) { time = duration - (time - duration); direction = -1; }
      else if (time < 0) { time = -time; direction = 1; }
      apply(Math.max(0, Math.min(duration, time)));
    } else if (duration > 0) {
      time = ((time % duration) + duration) % duration;
      apply(time);
    } else {
      apply(0);
    }
  }

  function reset() {
    ensureBound();
    time = 0;
    direction = 1;
    finished = false;
    apply(0);
  }

  return {
    timeline,
    duration,
    seek,
    update,
    reset,
    pause() { playing = false; },
    play() { playing = true; },
    get time() { return time; },
    get finished() { return finished; },
    get playing() { return playing; },
    get trackCount() { return ensureBound().length; },
    get targetIds() { return ensureBound().map((entry) => entry.track.id); },
  };
}

/** Ringkasan timeline untuk getStats()/konsol. */
export function describeTimeline(player) {
  if (!player || !player.timeline) return null;
  return {
    name: player.timeline.name,
    duration: Number(player.duration.toFixed(2)),
    time: Number(player.time.toFixed(2)),
    loop: player.timeline.loop,
    tracks: player.trackCount,
    targets: player.targetIds,
    finished: player.finished,
  };
}
