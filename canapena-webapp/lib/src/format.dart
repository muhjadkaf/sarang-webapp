const List<String> _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String formatDate(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_months[local.month - 1]} ${local.year} $hour:$minute';
}

String formatShortDate(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  return '${local.day} ${_months[local.month - 1]} ${local.year}';
}

String formatClock(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String formatRelative(DateTime? value) {
  if (value == null) return 'belum pernah';
  final diff = DateTime.now().difference(value);
  if (diff.inSeconds < 45) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

String statusLabel(String status) => switch (status) {
      'baru' => 'Baru',
      'draf' => 'Draf',
      'proses' => 'Proses',
      'selesai' => 'Selesai',
      'batal' => 'Batal',
      _ => status.isEmpty ? 'Baru' : status,
    };

String surveyStatusLabel(String status) => switch (status) {
      'draf' => 'Draf',
      'terkirim' => 'Menunggu validasi',
      'valid' => 'Valid',
      'ditolak' => 'Ditolak',
      _ => statusLabel(status),
    };

String roleLabel(String role) => switch (role) {
      'admin' => 'Admin',
      'ratu' => 'Ratu',
      'kasir' => 'Kasir',
      'surveyor' => 'Surveyor',
      'kurir' => 'Kurir',
      'pustakawan' => 'Pustakawan',
      'anggota' => 'Anggota',
      'semut' => 'Semut',
      _ => role,
    };

