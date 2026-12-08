import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/public_content_api.dart';
import '../format.dart';
import 'campaign.dart';
import 'kitabisa_style.dart';

/// Formulir donasi: donatur memilih pos anggaran (RAB) dan/atau tugas,
/// lalu mengirim konfirmasi ke pengurus. Data tersimpan sebagai
/// `donation_intent` di D1 (status `pending`) sampai pengurus memverifikasi
/// transfer dan mencatatnya ke Odoo.
class DonationIntentForm extends StatefulWidget {
  const DonationIntentForm({super.key, required this.campaign});

  final CampaignView campaign;

  @override
  State<DonationIntentForm> createState() => _DonationIntentFormState();
}

class _DonationIntentFormState extends State<DonationIntentForm> {
  final PublicContentApi _api = PublicContentApi();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _note = TextEditingController();

  String? _budgetLine;
  String? _task;
  bool _submitting = false;
  String? _reference;

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = num.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final donorName = _name.text.trim();
    if (donorName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama donatur wajib diisi.')),
      );
      return;
    }
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal donasi harus lebih dari 0.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final host = Uri.base.host;
      final domain = host.contains('.') ? host : 'canapena';
      final result = await _api.submitDonationIntent(domain, {
        'project_id': widget.campaign.id,
        'budget_line': _budgetLine ?? '',
        'task': _task ?? '',
        'amount': amount,
        'donor_name': donorName,
        'phone': _phone.text.trim(),
        'note': _note.text.trim(),
      });
      if (!mounted) return;
      setState(() {
        _reference = '${result['id'] ?? ''}';
        _amount.clear();
        _note.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Konfirmasi terkirim. Kode referensi: ${_reference!.isEmpty ? '-' : _reference}. '
            'Transfer ke BJB 0151.8092.94100 a.n. YASCANAPENA lalu kirim bukti ke pengurus.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim konfirmasi: $error')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rabLines = widget.campaign.rab;
    final missions = widget.campaign.missions;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Konfirmasi donasi ke pos anggaran',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih pos anggaran (RAB) atau tugas yang ingin Anda dukung, lalu kirim '
              'konfirmasi. Pengurus akan memverifikasi transfer dan mencatatnya.',
              style: TextStyle(fontSize: 12, color: kMuted, height: 1.5),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _budgetLine,
              decoration: const InputDecoration(
                labelText: 'Pos anggaran (RAB)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('Umum (tanpa pos khusus)')),
                for (final line in rabLines)
                  DropdownMenuItem<String>(
                    value: line.name,
                    child: Text('${line.name} — Rp ${line.amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\\d)(?=(\\d{3})+$)'), (m) => '${m[1]}.')}'),
                  ),
              ],
              onChanged: (value) => setState(() => _budgetLine = value),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _task,
              decoration: const InputDecoration(
                labelText: 'Tugas (opsional)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('Tanpa tugas khusus')),
                for (final mission in missions)
                  DropdownMenuItem<String>(value: mission.name, child: Text(mission.name)),
              ],
              onChanged: (value) => setState(() => _task = value),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Nominal donasi (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nama donatur',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_reference != null && _reference!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF6F1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'Referensi konfirmasi: $_reference',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_outlined, size: 18),
                label: const Text('Kirim konfirmasi donasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
