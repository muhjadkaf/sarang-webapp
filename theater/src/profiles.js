export const ANIMATION_PROFILES = Object.freeze([
  {
    id: 'premium-showcase',
    label: 'Premium Showcase',
    description: 'Alur lengkap: boot, scan, mix, premium, hasil.',
    sequence: ['boot', 'scan', 'mix', 'premium', 'result'],
    autoplay: true,
    scene: 'boot',
  },
  {
    id: 'fast-scan',
    label: 'Fast Scan',
    description: 'Ringkas untuk live cepat: boot, scan, hasil.',
    sequence: ['boot', 'scan', 'result'],
    autoplay: true,
    scene: 'boot',
  },
  {
    id: 'process-sop',
    label: 'SOP Proses',
    description: 'Tampilkan tahap peracikan lengkap.',
    sequence: ['boot', 'scan', 'mix', 'process', 'result'],
    autoplay: true,
    scene: 'boot',
  },
  {
    id: 'bottle-focus',
    label: 'Fokus Botol',
    description: 'Zoom botol tanpa auto sequence.',
    sequence: ['bottle'],
    autoplay: false,
    scene: 'bottle',
  },
  {
    id: 'racks-overview',
    label: 'Rak Semua Botol',
    description: 'Tampilkan semua bentuk botol.',
    sequence: ['racks'],
    autoplay: false,
    scene: 'racks',
  },
  {
    id: 'premium-reveal',
    label: 'Premium Reveal',
    description: 'Efek premium reveal lalu hasil.',
    sequence: ['boot', 'scan', 'mix', 'premium', 'result'],
    autoplay: true,
    scene: 'boot',
  },
  {
    id: 'inject-showcase',
    label: 'Inject Showcase',
    description: 'Tampilkan proses injeksi pewarna.',
    sequence: ['boot', 'scan', 'inject', 'result'],
    autoplay: false,
    scene: 'inject',
  },
  {
    id: 'shake-demo',
    label: 'Shake Demo',
    description: 'Tampilkan efek kocok.',
    sequence: ['boot', 'shake', 'result'],
    autoplay: false,
    scene: 'shake',
  },
]);

export function findAnimationProfile(id) {
  return ANIMATION_PROFILES.find((p) => p.id === id) ?? ANIMATION_PROFILES[0];
}