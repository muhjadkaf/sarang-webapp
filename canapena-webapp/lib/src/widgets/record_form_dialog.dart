import 'package:flutter/material.dart';

/// Satu kolom pada form menu bersama.
class MenuFormField {
  const MenuFormField({
    required this.key,
    required this.label,
    this.hint,
    this.icon,
    this.multiline = false,
    this.numeric = false,
    this.uppercase = false,
    this.required = false,
  });

  final String key;
  final String label;
  final String? hint;
  final IconData? icon;
  final bool multiline;
  final bool numeric;
  final bool uppercase;
  final bool required;
}

/// Satu pilihan status pada form menu bersama.
class MenuFormStatus {
  const MenuFormStatus(this.value, this.label);

  final String value;
  final String label;
}

/// Dialog form bersama untuk semua menu cermin.
///
/// Layar menu hanya mendeklarasikan kolom dan pilihan statusnya; dialog,
/// validasi wajib-isi, konversi angka, dan penanda `updated` diurus di sini.
/// Hasilnya `Map<String, dynamic>` siap dikirim ke `saveRecord`.
Future<Map<String, dynamic>?> showMenuForm(
  BuildContext context, {
  required String title,
  required List<MenuFormField> fields,
  List<MenuFormStatus> statuses = const [],
  Map<String, dynamic> initial = const {},
  String statusKey = 'status',
  String saveLabel = 'Simpan',
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _MenuFormDialog(
      title: title,
      fields: fields,
      statuses: statuses,
      initial: initial,
      statusKey: statusKey,
      saveLabel: saveLabel,
    ),
  );
}

class _MenuFormDialog extends StatefulWidget {
  const _MenuFormDialog({
    required this.title,
    required this.fields,
    required this.statuses,
    required this.initial,
    required this.statusKey,
    required this.saveLabel,
  });

  final String title;
  final List<MenuFormField> fields;
  final List<MenuFormStatus> statuses;
  final Map<String, dynamic> initial;
  final String statusKey;
  final String saveLabel;

  @override
  State<_MenuFormDialog> createState() => _MenuFormDialogState();
}

class _MenuFormDialogState extends State<_MenuFormDialog> {
  late final Map<String, TextEditingController> _controllers;
  late String _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final field in widget.fields)
        field.key: TextEditingController(text: _initialText(field)),
    };
    final current = _text(widget.statusKey);
    _status = current.isNotEmpty
        ? current
        : (widget.statuses.isEmpty ? '' : widget.statuses.first.value);
  }

  String _text(String key) {
    final value = widget.initial[key];
    if (value == null) return '';
    if (value is num) {
      return value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';
    }
    return '$value'.trim();
  }

  String _initialText(MenuFormField field) {
    if (field.numeric) {
      final value = widget.initial[field.key];
      if (value is num) {
        return value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';
      }
    }
    return _text(field.key);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  static double? _number(String text) {
    final cleaned = text.trim().replaceAll(' ', '').replaceAll('.', '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned.contains(',') ? cleaned.replaceAll(',', '.') : cleaned);
  }

  void _submit() {
    for (final field in widget.fields) {
      if (!field.required) continue;
      if ((_controllers[field.key]?.text ?? '').trim().isEmpty) {
        setState(() => _error = '${field.label} wajib diisi.');
        return;
      }
    }
    final result = <String, dynamic>{};
    for (final field in widget.fields) {
      final raw = (_controllers[field.key]?.text ?? '').trim();
      if (field.numeric) {
        result[field.key] = _number(raw) ?? 0;
      } else {
        result[field.key] = field.uppercase ? raw.toUpperCase() : raw;
      }
    }
    if (widget.statuses.isNotEmpty) result[widget.statusKey] = _status;
    result['updated'] = DateTime.now().toIso8601String();
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final field in widget.fields) ...[
                TextField(
                  controller: _controllers[field.key],
                  keyboardType: field.numeric ? TextInputType.number : TextInputType.text,
                  textCapitalization:
                      field.uppercase ? TextCapitalization.characters : TextCapitalization.sentences,
                  minLines: field.multiline ? 3 : 1,
                  maxLines: field.multiline ? 8 : 1,
                  decoration: InputDecoration(
                    labelText: field.label,
                    hintText: field.hint,
                    prefixIcon: field.icon == null ? null : Icon(field.icon),
                    alignLabelWithHint: field.multiline,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (widget.statuses.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    for (final status in widget.statuses)
                      DropdownMenuItem(value: status.value, child: Text(status.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: Text(widget.saveLabel)),
      ],
    );
  }
}
