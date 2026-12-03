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

String roleLabel(String role) => switch (role) {
      'admin' => 'Admin',
      'ratu' => 'Ratu',
      'kasir' => 'Kasir',
      'semut' => 'Semut',
      _ => role,
    };

extension StringExtension on String {
  String get capitalize => this[0].toUpperCase() + substring(1).toLowerCase();
}
