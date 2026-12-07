import 'package:flutter/material.dart';

import '../app.dart';
import '../api/local_api.dart';

class SarangTemplateEditorScreen extends StatefulWidget {
  const SarangTemplateEditorScreen({super.key, required this.template});

  final Map<String, dynamic> template;

  @override
  State<SarangTemplateEditorScreen> createState() => _SarangTemplateEditorScreenState();
}

class _TaskLine {
  _TaskLine({String name = '', String hours = '0', String deadline = '', String? id})
      : id = id,
        nameCtrl = TextEditingController(text: name),
        hoursCtrl = TextEditingController(text: hours),
        deadlineCtrl = TextEditingController(text: deadline);
  final String? id;
  final TextEditingController nameCtrl;
  final TextEditingController hoursCtrl;
  final TextEditingController deadlineCtrl;
  void dispose() {
    nameCtrl.dispose();
    hoursCtrl.dispose();
    deadlineCtrl.dispose();
  }
}

class _MilestoneLine {
  _MilestoneLine({String name = '', String deadline = '', String sequence = '0', String? id})
      : id = id,
        nameCtrl = TextEditingController(text: name),
        deadlineCtrl = TextEditingController(text: deadline),
        sequenceCtrl = TextEditingController(text: sequence);
  final String? id;
  final TextEditingController nameCtrl;
  final TextEditingController deadlineCtrl;
  final TextEditingController sequenceCtrl;
  void dispose() {
    nameCtrl.dispose();
    deadlineCtrl.dispose();
    sequenceCtrl.dispose();
  }
}

class _RabLine {
  _RabLine({String name = '', String amount = '0', String? id})
      : id = id,
        nameCtrl = TextEditingController(text: name),
        amountCtrl = TextEditingController(text: amount);
  final String? id;
  final TextEditingController nameCtrl;
  final TextEditingController amountCtrl;
  void dispose() {
    nameCtrl.dispose();
    amountCtrl.dispose();
  }
}

class _SarangTemplateEditorScreenState extends State<SarangTemplateEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  final List<_TaskLine> _tasks = [];
  final List<_MilestoneLine> _milestones = [];
  final List<_RabLine> _rab = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: '${widget.template['name'] ?? ''}');
    _descCtrl = TextEditingController(text: '${widget.template['description'] ?? ''}');
    for (final t in (widget.template['tasks'] as List? ?? const []).whereType<Map>()) {
      _tasks.add(_TaskLine(
        id: t['id']?.toString(),
        name: '${t['name'] ?? ''}',
        hours: '${t['allocated_hours'] ?? 0}',
        deadline: '${t['date_deadline'] ?? ''}',
      ));
    }
    for (final m in (widget.template['milestones'] as List? ?? const []).whereType<Map>()) {
      _milestones.add(_MilestoneLine(
        id: m['id']?.toString(),
        name: '${m['name'] ?? ''}',
        deadline: '${m['deadline'] ?? ''}',
        sequence: '${m['sequence'] ?? 0}',
      ));
    }
    for (final r in (widget.template['rab_lines'] as List? ?? const []).whereType<Map>()) {
      _rab.add(_RabLine(
        id: r['id']?.toString(),
        name: '${r['name'] ?? ''}',
        amount: '${r['planned_amount'] ?? 0}',
      ));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    for (final t in _tasks) t.dispose();
    for (final m in _milestones) m.dispose();
    for (final r in _rab) r.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_nameCtrl.text.trim().isEmpty) return 'Nama template wajib diisi.';
    for (final t in _tasks) {
      if (t.nameCtrl.text.trim().isEmpty) return 'Nama task wajib diisi.';
      final h = double.tryParse(t.hoursCtrl.text.trim());
      if (h == null || h < 0) return 'Jam task tidak valid.';
    }
    for (final m in _milestones) {
      if (m.nameCtrl.text.trim().isEmpty) return 'Nama milestone wajib diisi.';
      final s = int.tryParse(m.sequenceCtrl.text.trim());
      if (s == null || s < 0) return 'Urutan milestone tidak valid.';
    }
    for (final r in _rab) {
      final a = double.tryParse(r.amountCtrl.text.trim());
      if (a == null || a < 0) return 'Nominal RAB tidak valid.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() { _busy = true; _error = null; });
    final api = AppScope.of(context).api;
    final tasks = _tasks.map((t) => {
      if (t.id != null && t.id!.isNotEmpty) 'id': int.tryParse(t.id!),
      'name': t.nameCtrl.text.trim(),
      'allocated_hours': double.tryParse(t.hoursCtrl.text.trim()) ?? 0,
      'date_deadline': t.deadlineCtrl.text.trim().isEmpty ? null : t.deadlineCtrl.text.trim(),
    }).toList();
    final milestones = _milestones.map((m) => {
      if (m.id != null && m.id!.isNotEmpty) 'id': int.tryParse(m.id!),
      'name': m.nameCtrl.text.trim(),
      'deadline': m.deadlineCtrl.text.trim().isEmpty ? null : m.deadlineCtrl.text.trim(),
      'sequence': int.tryParse(m.sequenceCtrl.text.trim()) ?? 0,
    }).toList();
    final rab = _rab.map((r) => {
      if (r.id != null && r.id!.isNotEmpty) 'id': int.tryParse(r.id!),
      'name': r.nameCtrl.text.trim(),
      'planned_amount': double.tryParse(r.amountCtrl.text.trim()) ?? 0,
    }).toList();
    try {
      await api.updateProjectTemplate('${widget.template['id']}', name: _nameCtrl.text.trim(), description: _descCtrl.text.trim(), tasks: tasks, milestones: milestones, rab: rab);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Template diperbarui.')));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editor template project')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama template')),
          const SizedBox(height: 12),
          TextField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Deskripsi'), maxLines: 3),
          const SizedBox(height: 20),
          _section('Task', _tasks, onAdd: () => setState(() => _tasks.add(_TaskLine())), onReorder: (o,n){ setState(() { if (n>o) n--; final x=_tasks.removeAt(o); _tasks.insert(n,x); }); }, builder: (i) {
            final t = _tasks[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: [
                  TextField(controller: t.nameCtrl, decoration: const InputDecoration(labelText: 'Nama task')),
                  TextField(controller: t.hoursCtrl, decoration: const InputDecoration(labelText: 'Jam'), keyboardType: TextInputType.number),
                  TextField(controller: t.deadlineCtrl, decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)')),
                  Align(alignment: Alignment.centerRight, child: IconButton(onPressed: () => setState(() { t.dispose(); _tasks.removeAt(i); }), icon: const Icon(Icons.delete_outline))),
                ]),
              ),
            );
          }),
          _section('Milestone', _milestones, onAdd: () => setState(() => _milestones.add(_MilestoneLine())), onReorder: (o,n){ setState(() { if (n>o) n--; final x=_milestones.removeAt(o); _milestones.insert(n,x); }); }, builder: (i) {
            final m = _milestones[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: [
                  TextField(controller: m.nameCtrl, decoration: const InputDecoration(labelText: 'Nama milestone')),
                  TextField(controller: m.deadlineCtrl, decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)')),
                  TextField(controller: m.sequenceCtrl, decoration: const InputDecoration(labelText: 'Urutan'), keyboardType: TextInputType.number),
                  Align(alignment: Alignment.centerRight, child: IconButton(onPressed: () => setState(() { m.dispose(); _milestones.removeAt(i); }), icon: const Icon(Icons.delete_outline))),
                ]),
              ),
            );
          }),
          _section('RAB', _rab, onAdd: () => setState(() => _rab.add(_RabLine())), onReorder: (o,n){ setState(() { if (n>o) n--; final x=_rab.removeAt(o); _rab.insert(n,x); }); }, builder: (i) {
            final r = _rab[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: [
                  TextField(controller: r.nameCtrl, decoration: const InputDecoration(labelText: 'Nama item RAB')),
                  TextField(controller: r.amountCtrl, decoration: const InputDecoration(labelText: 'Nominal'), keyboardType: TextInputType.number),
                  Align(alignment: Alignment.centerRight, child: IconButton(onPressed: () => setState(() { r.dispose(); _rab.removeAt(i); }), icon: const Icon(Icons.delete_outline))),
                ]),
              ),
            );
          }),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy ? const CircularProgressIndicator() : const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<dynamic> items, {required VoidCallback onAdd, required Widget Function(int) builder, required void Function(int, int) onReorder}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          IconButton(onPressed: onAdd, icon: const Icon(Icons.add)),
        ]),
        if (items.isEmpty) const Text('Belum ada item.'),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          onReorder: onReorder,
          children: [
            for (int i = 0; i < items.length; i++)
              KeyedSubtree(key: ValueKey(items[i]), child: builder(i)),
          ],
        ),
      ],
    );
  }
}