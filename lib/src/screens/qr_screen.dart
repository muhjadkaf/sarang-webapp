import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key, this.collectionKey = 'qr'});

  final String collectionKey;

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  final _generateController = TextEditingController();
  final _scanController = TextEditingController();
  String _payload = '';
  String? _verifyResult;
  bool _verifying = false;
  String? _error;
  List<LocalRecord> _records = const [];

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    try {
      final records = await AppScope.of(context).loadRecords(widget.collectionKey);
      if (!mounted) return;
      setState(() => _records = records);
    } catch (_) {}
  }

  @override
  void dispose() {
    _generateController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  bool _generating = false;

  Future<void> _generate() async {
    final subject = _generateController.text.trim();
    if (subject.isEmpty) {
      setState(() => _error = 'Isi payload terlebih dahulu.');
      return;
    }
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final code = await AppScope.of(context).client.generateQr(subject: subject);
      if (!mounted) return;
      setState(() {
        _payload = code;
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Fallback: tampilkan payload lokal bila server tidak tersedia.
      setState(() {
        _payload = subject;
        _error = e.toString();
        _generating = false;
      });
    }
  }

  Future<void> _verify() async {
    final code = _scanController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Masukkan kode QR.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
      _verifyResult = null;
    });
    try {
      final result = await AppScope.of(context).client.verifyQr(code);
      if (!mounted) return;
      setState(() {
        _verifyResult = result;
        _verifying = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _verifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Sarang')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_records.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_records.length} catatan tersimpan · ${widget.collectionKey}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    for (final record in _records)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.qr_code_2, size: 20),
                        title: Text(record.title),
                        subtitle: Text([
                          if (recordText(record.data, 'description').isNotEmpty)
                            recordText(record.data, 'description'),
                          statusLabel(recordText(record.data, 'status')),
                          if (recordText(record.data, 'place').isNotEmpty)
                            recordText(record.data, 'place'),
                        ].join(' · ')),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Generate QR', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _generateController,
                    decoration: const InputDecoration(
                      labelText: 'Payload / ID (misi, sumber daya, dll.)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    icon: _generating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.qr_code),
                    label: const Text('Buat QR'),
                  ),
                  if (_payload.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: QrImageView(
                        data: _payload,
                        version: QrVersions.auto,
                        size: 200,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(_payload, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Scan / Verifikasi QR', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _scanController,
                    decoration: const InputDecoration(
                      labelText: 'Kode QR (tempel hasil scan)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _verifying ? null : _verify,
                    icon: _verifying
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.verified),
                    label: const Text('Verifikasi'),
                  ),
                  if (_verifyResult != null) ...[
                    const SizedBox(height: 8),
                    Text('Hasil: $_verifyResult', style: const TextStyle(color: Colors.green)),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}