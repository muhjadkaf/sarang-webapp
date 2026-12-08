import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import 'kitabisa_style.dart';

/// Penyusun transparansi program untuk ratu/admin: RAB, milestone (kanban),
/// rincian misi, dan kabar terbaru (progres/kendala/rencana).
class ProjectPlanEditorScreen extends StatefulWidget {
  const ProjectPlanEditorScreen({super.key, required this.record});

  final LocalRecord record;

  @override
  State<ProjectPlanEditorScreen> createState() => _ProjectPlanEditorScreenState();
}

class _ProjectPlanEditorScreenState extends State<ProjectPlanEditorScreen> {
  final List<TextEditingController> _controllers = [];

  late List<Map<String, dynamic>> _rab;
  late List<Map<String, dynamic>> _milestones;
  late List<Map<String, dynamic>> _missions;
  late List<Map<String, dynamic>> _updates;
  late bool _published;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = widget.record.data;
    _rab = _maps(data['rab_json']);
    _milestones = _maps(data['milestones']);
    _missions = _maps(data['missions'] ?? data['tasks']);
    _updates = _maps(data['updates']);
    _published = data['is_published'] == true;
    for (final list in [_rab, _milestones, _missions, _updates]) {
      for (final item in list) {
        item['_key'] ??= '${DateTime.now().microsecondsSinceEpoch}-${list.length}-${item.hashCode}';
      }
    }
  }

  static List<Map<String, dynamic>> _maps(Object? raw) {
    if (raw is! List) return [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String text) {
    final controller = TextEditingController(text: text);
    _controllers.add(controller);
    return controller;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  double _parseAmount(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0;
  }

  DateTime? _parseDateTime(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;
    final match = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(trimmed);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(3)!),
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
    );
  }

  String _formatDeadline(DateTime? value) {
    if (value == null) return '';
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }

  double get _rabTotal => _rab.fold<double>(0, (total, line) => total + _amountOf(line));

  double _amountOf(Map<String, dynamic> line) {
    final raw = line['planned_amount'] ?? line['amount'] ?? 0;
    if (raw is num) return raw.toDouble();
    return double.tryParse('$raw'.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  Future<void> _save() async {
    final total = _rabTotal;
    final target = recordNumber(widget.record.data, 'funding_target') ?? 0;
    setState(() => _saving = true);
    try {
      await AppScope.of(context).api.saveProjectActivity(
        id: widget.record.id,
        data: {
          ...widget.record.data,
          'rab_json': _rab.map((line) => Map<String, dynamic>.from(line)..remove('_key')).toList(),
          'budget_total': total > 0 ? total : target,
          'funding_target': target > 0 ? target : total,
          'milestones': _milestones.map((item) => Map<String, dynamic>.from(item)..remove('_key')).toList(),
          'missions': _missions.map((item) => Map<String, dynamic>.from(item)..remove('_key')).toList(),
          'tasks': _missions.map((item) => Map<String, dynamic>.from(item)..remove('_key')).toList(),
          'updates': _updates.map((item) => Map<String, dynamic>.from(item)..remove('_key')).toList(),
          'is_published': _published,
        },
      );
      if (!mounted) return;
      _toast('Rencana program disimpan.');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('Gagal menyimpan rencana: $error');
    }
  }

  Future<void> _editRab([Map<String, dynamic>? line]) async {
    final name = _controller('${line?['name'] ?? ''}');
    final category = _controller('${line?['category'] ?? line?['account'] ?? ''}');
    final note = _controller('${line?['note'] ?? ''}');
    final amount = _controller(_amountOf(line ?? const {}) > 0 ? _amountOf(line!).round().toString() : '');
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(line == null ? 'Tambah mata anggaran' : 'Ubah mata anggaran'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama mata anggaran'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: category,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    hintText: 'Bahan, honor, transport, operasional…',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah (Rp)', hintText: 'contoh: 2500000'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Keterangan (opsional)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, {
              'name': name.text.trim(),
              'category': category.text.trim(),
              'note': note.text.trim(),
              'planned_amount': _parseAmount(amount.text),
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (values == null || !mounted) return;
    if ('${values['name']}'.isEmpty) {
      _toast('Nama mata anggaran wajib diisi.');
      return;
    }
    setState(() {
      if (line == null) {
        _rab.add({...values, '_key': '${DateTime.now().microsecondsSinceEpoch}'});
      } else {
        line.addAll(values);
      }
    });
  }

  Future<void> _editMilestone([Map<String, dynamic>? milestone]) async {
    final name = _controller('${milestone?['name'] ?? ''}');
    final deadline = _controller('${milestone?['deadline'] ?? ''}');
    final note = _controller('${milestone?['note'] ?? ''}');
    var status = '${milestone?['status'] ?? 'rencana'}'.toLowerCase();
    if (status != 'berjalan' && status != 'selesai') status = 'rencana';
    var progress = (recordNumber(milestone ?? const {}, 'progress') ?? 0).round();
    if (progress > 0 && progress <= 1) progress = (progress * 100).round();
    progress = progress.clamp(0, 100);
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(milestone == null ? 'Tambah milestone' : 'Ubah milestone'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama milestone'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: deadline,
                    decoration: const InputDecoration(
                      labelText: 'Tenggat',
                      hintText: 'YYYY-MM-DD, contoh: 2026-12-31',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'rencana', child: Text('Rencana')),
                      DropdownMenuItem(value: 'berjalan', child: Text('Berjalan')),
                      DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        status = value ?? status;
                        if (status == 'selesai') progress = 100;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Progres', style: TextStyle(fontSize: 12, color: kMuted)),
                      Expanded(
                        child: Slider(
                          value: progress.toDouble(),
                          max: 100,
                          divisions: 20,
                          label: '$progress%',
                          onChanged: (value) => setDialogState(() {
                            progress = value.round();
                            if (progress >= 100) status = 'selesai';
                            if (progress > 0 && progress < 100 && status == 'rencana') status = 'berjalan';
                          }),
                        ),
                      ),
                      Text('$progress%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  TextField(
                    controller: note,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'name': name.text.trim(),
                'deadline': _parseDateTime(deadline.text) == null
                    ? deadline.text.trim()
                    : _formatDeadline(_parseDateTime(deadline.text)),
                'status': status,
                'progress': progress,
                'note': note.text.trim(),
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (values == null || !mounted) return;
    if ('${values['name']}'.isEmpty) {
      _toast('Nama milestone wajib diisi.');
      return;
    }
    setState(() {
      if (milestone == null) {
        _milestones.add({...values, '_key': '${DateTime.now().microsecondsSinceEpoch}'});
      } else {
        milestone.addAll(values);
      }
    });
  }

  Future<void> _editMission([Map<String, dynamic>? mission]) async {
    final name = _controller('${mission?['name'] ?? ''}');
    final deadline = _controller('${mission?['deadline'] ?? ''}');
    final note = _controller('${mission?['note'] ?? ''}');
    var status = '${mission?['status'] ?? 'rencana'}'.toLowerCase();
    if (status == 'draf' || status == 'baru') status = 'rencana';
    if (status != 'berjalan' && status != 'selesai') status = 'rencana';
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(mission == null ? 'Tambah misi pekerjaan' : 'Ubah misi pekerjaan'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama misi / pekerjaan'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: deadline,
                    decoration: const InputDecoration(labelText: 'Tenggat (opsional)', hintText: 'YYYY-MM-DD'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'rencana', child: Text('Rencana')),
                      DropdownMenuItem(value: 'berjalan', child: Text('Berjalan')),
                      DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                    ],
                    onChanged: (value) => setDialogState(() => status = value ?? status),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: note,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'name': name.text.trim(),
                'deadline': _parseDateTime(deadline.text) == null ? deadline.text.trim() : _formatDeadline(_parseDateTime(deadline.text)),
                'status': status,
                'note': note.text.trim(),
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (values == null || !mounted) return;
    if ('${values['name']}'.isEmpty) {
      _toast('Nama misi wajib diisi.');
      return;
    }
    setState(() {
      if (mission == null) {
        _missions.add({...values, '_key': '${DateTime.now().microsecondsSinceEpoch}'});
      } else {
        mission.addAll(values);
      }
    });
  }

  Future<void> _editUpdate([Map<String, dynamic>? update]) async {
    final title = _controller('${update?['title'] ?? ''}');
    final note = _controller('${update?['note'] ?? ''}');
    final at = _controller(
      '${update?['at'] ?? update?['date'] ?? ''}'.isEmpty
          ? _formatDeadline(DateTime.now())
          : '${update?['at'] ?? update?['date']}',
    );
    var kind = '${update?['kind'] ?? update?['type'] ?? 'progres'}'.toLowerCase();
    if (!const ['progres', 'kendala', 'rencana', 'laporan'].contains(kind)) kind = 'progres';
    var progress = (recordNumber(update ?? const {}, 'progress') ?? 0).round();
    progress = progress.clamp(0, 100);
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(update == null ? 'Tulis kabar terbaru' : 'Ubah kabar terbaru'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: kind,
                    decoration: const InputDecoration(labelText: 'Jenis kabar'),
                    items: const [
                      DropdownMenuItem(value: 'progres', child: Text('Progres')),
                      DropdownMenuItem(value: 'kendala', child: Text('Kendala')),
                      DropdownMenuItem(value: 'rencana', child: Text('Rencana berikutnya')),
                      DropdownMenuItem(value: 'laporan', child: Text('Laporan')),
                    ],
                    onChanged: (value) => setDialogState(() => kind = value ?? kind),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Judul kabar'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: note,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Isi kabar',
                      hintText: 'Ceritakan progres, kendala lapangan, atau rencana berikutnya.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: at,
                    decoration: const InputDecoration(labelText: 'Tanggal', hintText: 'YYYY-MM-DD'),
                  ),
                  Row(
                    children: [
                      const Text('Progres program', style: TextStyle(fontSize: 12, color: kMuted)),
                      Expanded(
                        child: Slider(
                          value: progress.toDouble(),
                          max: 100,
                          divisions: 20,
                          label: '$progress%',
                          onChanged: (value) => setDialogState(() => progress = value.round()),
                        ),
                      ),
                      Text('$progress%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'kind': kind,
                'title': title.text.trim(),
                'note': note.text.trim(),
                'at': _parseDateTime(at.text)?.toIso8601String() ?? DateTime.now().toIso8601String(),
                'progress': progress,
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (values == null || !mounted) return;
    if ('${values['title']}'.isEmpty && '${values['note']}'.isEmpty) {
      _toast('Isi judul atau keterangan kabar.');
      return;
    }
    setState(() {
      if (update == null) {
        _updates.add({...values, '_key': '${DateTime.now().microsecondsSinceEpoch}'});
      } else {
        update.addAll(values);
      }
    });
  }

  void _remove(List<Map<String, dynamic>> list, Map<String, dynamic> item) {
    setState(() => list.remove(item));
  }

  @override
  Widget build(BuildContext context) {
    final title = recordText(widget.record.data, 'title');
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rencana & Transparansi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(
                title.isEmpty ? 'Program' : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: kMuted, fontWeight: FontWeight.w400),
              ),
            ],
          ),
          actions: [
            if (_saving)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Simpan'),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            Material(
              color: Colors.white,
              child: Column(
                children: [
                  SwitchListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    value: _published,
                    onChanged: (value) => setState(() => _published = value),
                    title: const Text('Tampilkan rencana ini di situs publik'),
                    subtitle: const Text('RAB, milestone, dan kabar hanya tampil bila program dipublikasikan.'),
                  ),
                  const TabBar(
                    labelColor: kBlue,
                    unselectedLabelColor: kMuted,
                    indicatorColor: kBlue,
                    tabs: [
                      Tab(icon: Icon(Icons.receipt_long_outlined, size: 18), text: 'RAB'),
                      Tab(icon: Icon(Icons.view_kanban_outlined, size: 18), text: 'Milestone'),
                      Tab(icon: Icon(Icons.campaign_outlined, size: 18), text: 'Kabar'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildRabTab(),
                  _buildMilestoneTab(),
                  _buildUpdateTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRabTab() {
    return _PlanList(
      header: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rencana Anggaran Biaya',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
                ),
                Text(
                  'Total ${rupiah(_rabTotal)} — tampil terbuka untuk donatur.',
                  style: const TextStyle(fontSize: 11.5, color: kMuted),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => _editRab(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Mata anggaran'),
          ),
        ],
      ),
      emptyMessage: 'Belum ada mata anggaran. Tambahkan rincian agar donatur melihat ke mana dana digunakan.',
      children: [
        for (final line in _rab)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.payments_outlined, color: kBlue),
              title: Text('${line['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text(
                [
                  if ('${line['category'] ?? ''}'.isNotEmpty) '${line['category']}',
                  if ('${line['note'] ?? ''}'.isNotEmpty) '${line['note']}',
                ].join(' · '),
                style: const TextStyle(fontSize: 11.5, color: kMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(rupiah(_amountOf(line)), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  IconButton(
                    tooltip: 'Ubah',
                    onPressed: () => _editRab(line),
                    icon: const Icon(Icons.edit_outlined, size: 18, color: kBlue),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    onPressed: () => _remove(_rab, line),
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFC62828)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMilestoneTab() {
    return _PlanList(
      header: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Milestone & misi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
                ),
                Text(
                  'Tampil sebagai papan kanban: Rencana, Berjalan, Selesai.',
                  style: TextStyle(fontSize: 11.5, color: kMuted),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _editMission(),
                icon: const Icon(Icons.checklist, size: 18),
                label: const Text('Misi'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _editMilestone(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Milestone'),
              ),
            ],
          ),
        ],
      ),
      emptyMessage: 'Belum ada milestone. Susun tahapan program agar donatur tahu rencana dan tenggatnya.',
      children: [
        for (final milestone in _milestones)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                switch ('${milestone['status'] ?? 'rencana'}') {
                  'selesai' => Icons.check_circle,
                  'berjalan' => Icons.timelapse,
                  _ => Icons.flag_outlined,
                },
                color: switch ('${milestone['status'] ?? 'rencana'}') {
                  'selesai' => kGreen,
                  'berjalan' => kBlue,
                  _ => kMuted,
                },
              ),
              title: Text('${milestone['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text(
                [
                  if ('${milestone['deadline'] ?? ''}'.isNotEmpty) 'Tenggat ${milestone['deadline']}',
                  'Progres ${recordNumber(milestone, 'progress')?.round() ?? 0}%',
                  if ('${milestone['note'] ?? ''}'.isNotEmpty) '${milestone['note']}',
                ].join(' · '),
                style: const TextStyle(fontSize: 11.5, color: kMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ubah',
                    onPressed: () => _editMilestone(milestone),
                    icon: const Icon(Icons.edit_outlined, size: 18, color: kBlue),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    onPressed: () => _remove(_milestones, milestone),
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFC62828)),
                  ),
                ],
              ),
            ),
          ),
        if (_missions.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Rincian misi / pekerjaan',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kInk),
          ),
          const SizedBox(height: 6),
          for (final mission in _missions)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: Icon(
                  '${mission['status']}' == 'selesai'
                      ? Icons.check_circle
                      : ('${mission['status']}' == 'berjalan' ? Icons.timelapse : Icons.radio_button_unchecked),
                  size: 20,
                  color: '${mission['status']}' == 'selesai'
                      ? kGreen
                      : ('${mission['status']}' == 'berjalan' ? kBlue : kMuted),
                ),
                title: Text('${mission['name'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                subtitle: Text(
                  [
                    if ('${mission['deadline'] ?? ''}'.isNotEmpty) 'Tenggat ${mission['deadline']}',
                    if ('${mission['note'] ?? ''}'.isNotEmpty) '${mission['note']}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 11, color: kMuted),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Ubah',
                      onPressed: () => _editMission(mission),
                      icon: const Icon(Icons.edit_outlined, size: 18, color: kBlue),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: () => _remove(_missions, mission),
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFC62828)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildUpdateTab() {
    final sorted = [..._updates];
    sorted.sort((a, b) {
      final left = DateTime.tryParse('${a['at'] ?? a['date'] ?? ''}');
      final right = DateTime.tryParse('${b['at'] ?? b['date'] ?? ''}');
      if (left == null || right == null) return 0;
      return right.compareTo(left);
    });
    return _PlanList(
      header: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kabar terbaru',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
                ),
                Text(
                  'Tayangkan progres, kendala lapangan, dan rencana berikutnya.',
                  style: TextStyle(fontSize: 11.5, color: kMuted),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => _editUpdate(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Kabar'),
          ),
        ],
      ),
      emptyMessage: 'Belum ada kabar. Tulis laporan pertama agar donatur melihat perkembangan program.',
      children: [
        for (final update in sorted)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                switch ('${update['kind'] ?? 'progres'}') {
                  'kendala' => Icons.report_problem_outlined,
                  'rencana' => Icons.event_note_outlined,
                  'laporan' => Icons.description_outlined,
                  _ => Icons.trending_up,
                },
                color: switch ('${update['kind'] ?? 'progres'}') {
                  'kendala' => const Color(0xFFC62828),
                  'rencana' => kBlue,
                  'laporan' => const Color(0xFF6A4FA3),
                  _ => kGreen,
                },
              ),
              title: Text(
                '${update['title'] ?? ''}'.isEmpty ? '${update['note'] ?? ''}' : '${update['title']}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: Text(
                [
                  switch ('${update['kind'] ?? 'progres'}') {
                    'kendala' => 'Kendala',
                    'rencana' => 'Rencana',
                    'laporan' => 'Laporan',
                    _ => 'Progres',
                  },
                  if ('${update['at'] ?? update['date'] ?? ''}'.isNotEmpty)
                    formatShortDate(DateTime.tryParse('${update['at'] ?? update['date']}')),
                  '${recordNumber(update, 'progress')?.round() ?? 0}%',
                ].join(' · '),
                style: const TextStyle(fontSize: 11, color: kMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ubah',
                    onPressed: () => _editUpdate(update),
                    icon: const Icon(Icons.edit_outlined, size: 18, color: kBlue),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    onPressed: () => _remove(_updates, update),
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFC62828)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanList extends StatelessWidget {
  const _PlanList({
    required this.header,
    required this.emptyMessage,
    required this.children,
  });

  final Widget header;
  final String emptyMessage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                const SizedBox(height: 14),
                if (children.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: kMuted),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              emptyMessage,
                              style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...children,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
