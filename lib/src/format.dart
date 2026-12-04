const List<String> _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String formatDate(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_months[local.month - 1]} ${local.year} $hour:$minute';
}

String missionStateLabel(String state) => switch (state) {
      'draft' => 'Draf',
      'assigned' => 'Ditugaskan',
      'accepted' => 'Diterima',
      'in_progress' => 'Dikerjakan',
      'reported' => 'Menunggu bukti',
      'done' => 'Selesai',
      'confirmed' => 'Dikonfirmasi',
      'rejected' => 'Ditolak',
      'cancelled' => 'Dibatalkan',
      _ => state.isEmpty ? 'Tanpa status' : state,
    };

String kindLabel(String kind) => switch (kind) {
      'commodity' => 'Komoditas',
      'facility' => 'Fasilitas',
      'bottle' => 'Botol',
      'cap' => 'Tutup',
      'liquid' => 'Parfum cair',
      'sticker' => 'Stiker',
      'packaging' => 'Kemasan',
      _ => kind.isEmpty ? 'Lainnya' : kind,
    };

String roleLabel(String role) => switch (role) {
      'member' => 'Semut',
      'steward' => 'Steward',
      'admin' => 'Admin platform',
      _ => role,
    };
