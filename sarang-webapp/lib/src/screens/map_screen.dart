import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/status_views.dart';
import 'collection_screen.dart';

/// Peta koloni tanpa plugin peta: titik disimpan di cermin D1 (`peta`) dan
/// diproyeksikan di kanvas. Tetap tampil saat Odoo/perangkat lain offline.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  List<LocalRecord> _points = const [];
  bool _loading = true;
  String? _error;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final points = await state.loadRecords('peta');
      if (!mounted) return;
      setState(() {
        _points = points;
        _loading = false;
      });
    } on ApiProblem catch (problem) {
      if (!mounted) return;
      setState(() {
        _error = problem.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat peta: $error';
        _loading = false;
      });
    }
  }

  Future<void> _addPoint() async {
    final point = await showDialog<_MapPoint>(
      context: context,
      builder: (_) => const _PointDialog(),
    );
    if (point == null || !mounted) return;
    try {
      await AppScope.of(context).saveRecord('peta', data: {
        'name': point.name,
        'description': point.description,
        'lat': point.lat,
        'lng': point.lng,
        'status': 'baru',
        'place': '${point.lat.toStringAsFixed(5)}, ${point.lng.toStringAsFixed(5)}',
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan titik: $error')));
    }
  }

  Future<void> _editPoint(LocalRecord record) async {
    final lat = recordNumber(record.data, 'lat') ?? 0;
    final lng = recordNumber(record.data, 'lng') ?? 0;
    final point = await showDialog<_MapPoint>(
      context: context,
      builder: (_) => _PointDialog(
        name: recordText(record.data, 'name'),
        description: recordText(record.data, 'description'),
        lat: lat,
        lng: lng,
      ),
    );
    if (point == null || !mounted) return;
    try {
      await AppScope.of(context).saveRecord('peta', id: record.id, data: {
        ...record.data,
        'name': point.name,
        'description': point.description,
        'lat': point.lat,
        'lng': point.lng,
        'place': '${point.lat.toStringAsFixed(5)}, ${point.lng.toStringAsFixed(5)}',
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan titik: $error')));
    }
  }

  Future<void> _deletePoint(LocalRecord record) async {
    try {
      await AppScope.of(context).deleteRecord(record.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus titik: $error')));
    }
  }

  void _openPoint(LocalRecord record) {
    setState(() => _selected = record.id);
    showRecordDetail(
      context,
      record,
      onEdit: () => _editPoint(record),
      onDelete: () => _deletePoint(record),
    );
  }

  void _handleTap(Offset position, Size size, _MapProjection projection) {
    LocalRecord? nearest;
    var best = 32.0;
    for (final record in _points) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat == null || lng == null) continue;
      final marker = projection.project(lat, lng, size);
      final distance = (marker - position).distance;
      if (distance < best) {
        best = distance;
        nearest = record;
      }
    }
    if (nearest != null) _openPoint(nearest);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final projection = _MapProjection.of(_points);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.map_outlined, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Peta koloni', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${_points.length} titik · ketuk penanda untuk detail',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _addPoint,
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text('Titik'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (_loading)
          const Expanded(child: LoadingView())
        else if (_error != null)
          Expanded(child: ErrorView(message: _error!, onRetry: _load))
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, 280);
                return GestureDetector(
                  onTapDown: (details) => _handleTap(details.localPosition, size, projection),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CustomPaint(
                      size: size,
                      painter: _MapPainter(points: _points, projection: projection, selected: _selected),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _points.isEmpty
                ? const EmptyView(
                    message: 'Belum ada titik peta.\nTambahkan titik pertama — datanya tersimpan di situs.',
                    icon: Icons.pin_drop_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _points.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final record = _points[index];
                      final lat = recordNumber(record.data, 'lat');
                      final lng = recordNumber(record.data, 'lng');
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: record.id == _selected
                                ? sarangGold.withValues(alpha: 0.25)
                                : scheme.secondaryContainer,
                            foregroundColor: scheme.onSecondaryContainer,
                            child: const Icon(Icons.place_outlined, size: 20),
                          ),
                          title: Text(record.title),
                          subtitle: Text(
                            [
                              if (lat != null && lng != null)
                                '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                              if (recordText(record.data, 'description').isNotEmpty)
                                recordText(record.data, 'description'),
                              formatRelative(record.updatedAt),
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(Icons.chevron_right, color: scheme.outline),
                          onTap: () => _openPoint(record),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}

class _MapPoint {
  const _MapPoint({required this.name, required this.description, required this.lat, required this.lng});

  final String name;
  final String description;
  final double lat;
  final double lng;
}

class _PointDialog extends StatefulWidget {
  const _PointDialog({this.name = '', this.description = '', this.lat = -8.17, this.lng = 113.7});

  final String name;
  final String description;
  final double lat;
  final double lng;

  @override
  State<_PointDialog> createState() => _PointDialogState();
}

class _PointDialogState extends State<_PointDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.name);
  late final TextEditingController _description = TextEditingController(text: widget.description);
  late final TextEditingController _lat = TextEditingController(text: widget.lat.toStringAsFixed(5));
  late final TextEditingController _lng = TextEditingController(text: widget.lng.toStringAsFixed(5));
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final lat = double.tryParse(_lat.text.trim().replaceAll(',', '.'));
    final lng = double.tryParse(_lng.text.trim().replaceAll(',', '.'));
    if (name.isEmpty) {
      setState(() => _error = 'Nama titik wajib diisi.');
      return;
    }
    if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
      setState(() => _error = 'Koordinat tidak valid (lat -90..90, lng -180..180).');
      return;
    }
    Navigator.of(context).pop(_MapPoint(name: name, description: _description.text.trim(), lat: lat, lng: lng));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Titik peta'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama titik')),
              const SizedBox(height: 10),
              TextField(controller: _description, decoration: const InputDecoration(labelText: 'Catatan')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Latitude'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _lng,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Longitude'),
                    ),
                  ),
                ],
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
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _MapProjection {
  const _MapProjection(this.south, this.north, this.west, this.east);

  final double south;
  final double north;
  final double west;
  final double east;

  factory _MapProjection.of(List<LocalRecord> records) {
    final points = <({double lat, double lng})>[];
    for (final record in records) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat != null && lng != null) points.add((lat: lat, lng: lng));
    }
    if (points.isEmpty) return const _MapProjection(-8.30, -8.05, 113.55, 113.85);

    var south = points.first.lat;
    var north = points.first.lat;
    var west = points.first.lng;
    var east = points.first.lng;
    for (final point in points) {
      if (point.lat < south) south = point.lat;
      if (point.lat > north) north = point.lat;
      if (point.lng < west) west = point.lng;
      if (point.lng > east) east = point.lng;
    }
    if ((north - south).abs() < 0.001) {
      south -= 0.005;
      north += 0.005;
    }
    if ((east - west).abs() < 0.001) {
      west -= 0.005;
      east += 0.005;
    }
    final latPad = (north - south) * 0.2;
    final lngPad = (east - west) * 0.2;
    return _MapProjection(south - latPad, north + latPad, west - lngPad, east + lngPad);
  }

  Offset project(double lat, double lng, Size size, {double padding = 26}) {
    final width = (size.width - padding * 2).clamp(1.0, double.infinity);
    final height = (size.height - padding * 2).clamp(1.0, double.infinity);
    final x = ((lng - west) / (east - west)) * width + padding;
    final y = (1 - (lat - south) / (north - south)) * height + padding;
    return Offset(
      x.clamp(padding, size.width - padding).toDouble(),
      y.clamp(padding, size.height - padding).toDouble(),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({required this.points, required this.projection, required this.selected});

  final List<LocalRecord> points;
  final _MapProjection projection;
  final String? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFF1E8DC);
    canvas.drawRect(Offset.zero & size, background);

    final grid = Paint()
      ..color = const Color(0x16000000)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final marker = Paint()..color = sarangSeed;
    final selectedMarker = Paint()..color = sarangGold;
    final halo = Paint()..color = sarangGold.withValues(alpha: 0.28);

    for (final record in points) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat == null || lng == null) continue;
      final offset = projection.project(lat, lng, size);
      final isSelected = record.id == selected;
      if (isSelected) canvas.drawCircle(offset, 20, halo);
      canvas.drawCircle(offset, isSelected ? 11 : 9, isSelected ? selectedMarker : marker);
      canvas.drawCircle(offset, isSelected ? 4 : 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.selected != selected;
}
