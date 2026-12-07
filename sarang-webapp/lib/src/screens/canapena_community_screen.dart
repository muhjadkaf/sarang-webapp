import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/local_api.dart';
import '../api/models.dart';
import '../app.dart';
import '../format.dart';

class CanapenaCommunityScreen extends StatefulWidget {
  const CanapenaCommunityScreen({super.key});

  @override
  State<CanapenaCommunityScreen> createState() => _CanapenaCommunityScreenState();
}

class _CanapenaCommunityScreenState extends State<CanapenaCommunityScreen> {
  List<Map<String, dynamic>> _members = const [];
  List<LocalRecord> _locations = const [];
  LocalRecord? _home;
  bool _loading = true;
  String? _error;
  bool _gpsEnabled = false;
  double? _lat;
  double? _lng;
  String _callUrl = '';
  String? _selected;

  @override
  void initState() {
    super.initState();
    _loadCallUrl();
    _load();
  }

  Future<void> _loadCallUrl() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _callUrl = prefs.getString('canapena.livekit.url') ?? '');
  }

  Future<void> _saveCallUrl(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('canapena.livekit.url', value.trim());
    if (!mounted) return;
    setState(() => _callUrl = value.trim());
  }

  Future<void> _load() async {
    final state = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final members = await state.api.sarangMemberships(colonyCode: 'canapena', status: 'approved');
      final locations = await state.loadRecords('komunitas_lokasi');
      final homes = await state.loadRecords('komunitas_rumah');
      if (!mounted) return;
      setState(() {
        _members = members;
        _locations = locations;
        _home = homes.isNotEmpty ? homes.first : null;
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
        _error = 'Gagal memuat komunitas Canapena: $error';
        _loading = false;
      });
    }
  }

  LocalRecord? _locationFor(String name) {
    for (final record in _locations) {
      if (recordText(record.data, 'name') == name) return record;
    }
    return null;
  }

  bool _isHome(LocalRecord? location) {
    final home = _home;
    if (home == null || location == null) return home == null;
    final hLat = recordNumber(home.data, 'lat');
    final hLng = recordNumber(home.data, 'lng');
    final lLat = recordNumber(location.data, 'lat');
    final lLng = recordNumber(location.data, 'lng');
    if (hLat == null || hLng == null || lLat == null || lLng == null) return false;
    return (hLat - lLat).abs() < 0.0005 && (hLng - lLng).abs() < 0.0005;
  }

  Future<void> _toggleGps() async {
    if (_gpsEnabled) {
      setState(() => _gpsEnabled = false);
      return;
    }
    final geo = html.window.navigator.geolocation;
    if (geo == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS tidak tersedia di perangkat ini.')),
      );
      return;
    }
    geo.getCurrentPosition().then((pos) async {
      final lat = (pos.coords?.latitude as num?)?.toDouble();
      final lng = (pos.coords?.longitude as num?)?.toDouble();
      if (lat == null || lng == null) return;
      final state = AppScope.of(context);
      final name = state.user?.displayName ?? 'Saya';
      final existing = _locationFor(name);
      await state.saveRecord(
        'komunitas_lokasi',
        id: existing?.id,
        data: {
          'name': name,
          'lat': lat,
          'lng': lng,
          'active': true,
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
      if (!mounted) return;
      setState(() {
        _gpsEnabled = true;
        _lat = lat;
        _lng = lng;
      });
      await _load();
    }).catchError((error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengaktifkan GPS: $error')),
      );
    });
  }

  Future<void> _setHomeHere() async {
    if (_lat == null || _lng == null) return;
    final state = AppScope.of(context);
    await state.saveRecord(
      'komunitas_rumah',
      id: _home?.id,
      data: {
        'name': 'Rumah Yayasan Canapena',
        'lat': _lat,
        'lng': _lng,
        'updated_at': DateTime.now().toIso8601String(),
      },
    );
    await _load();
  }

  void _handleTap(Offset position, Size size, _Projection projection) {
    final home = _home;
    LocalRecord? nearest;
    var best = 28.0;
    var isHomeTap = false;
    if (home != null) {
      final hLat = recordNumber(home.data, 'lat');
      final hLng = recordNumber(home.data, 'lng');
      if (hLat != null && hLng != null) {
        final offset = projection.project(hLat, hLng, size);
        final distance = (offset - position).distance;
        if (distance < best) {
          best = distance;
          isHomeTap = true;
        }
      }
    }
    for (final record in _locations) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat == null || lng == null) continue;
      final offset = projection.project(lat, lng, size);
      final distance = (offset - position).distance;
      if (distance < best) {
        best = distance;
        nearest = record;
        isHomeTap = false;
      }
    }
    if (isHomeTap && best < 28.0) {
      _showHomeMembers();
    } else if (nearest != null) {
      _showMember(nearest);
    }
  }

  void _showHomeMembers() {
    final home = _home;
    final atHome = <Map<String, dynamic>>[];
    final elsewhere = <Map<String, dynamic>>[];
    for (final member in _members) {
      final name = '${member['name'] ?? member['semut_id'] ?? ''}';
      final location = _locationFor(name);
      if (location == null || _isHome(location)) {
        atHome.add(member);
      } else {
        elsewhere.add(member);
      }
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(home == null ? 'Rumah yayasan' : recordText(home.data, 'name')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Anggota terdaftar di rumah yayasan: ${atHome.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                for (final member in atHome)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.home_outlined),
                    title: Text('${member['name'] ?? member['semut_id'] ?? '-'}'),
                    subtitle: Text('${member['role_code'] ?? member['status'] ?? ''}'),
                  ),
                const Divider(),
                Text('GPS aktif di tempat lain: ${elsewhere.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                for (final member in elsewhere)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text('${member['name'] ?? member['semut_id'] ?? '-'}'),
                    subtitle: Text(_locationLabel(_locationFor('${member['name'] ?? member['semut_id'] ?? ''}'))),
                  ),
                if (_members.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Belum ada anggota terdaftar.'),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  String _locationLabel(LocalRecord? location) {
    if (location == null) return 'Tidak ada lokasi';
    final lat = recordNumber(location.data, 'lat');
    final lng = recordNumber(location.data, 'lng');
    if (lat == null || lng == null) return 'Tidak ada lokasi';
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  void _showMember(LocalRecord record) {
    final name = recordText(record.data, 'name');
    final member = _members.firstWhere(
      (m) => '${m['name'] ?? m['semut_id'] ?? ''}' == name,
      orElse: () => <String, dynamic>{'name': name},
    );
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name.isEmpty ? 'Anggota' : name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${member['status'] ?? '-'}'),
            Text('Peran: ${member['role_code'] ?? '-'}'),
            Text('Lokasi: ${_locationLabel(record)}'),
            if (recordText(record.data, 'active') == 'true' || record.data['active'] == true)
              const Text('GPS aktif'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  Future<void> _openCall() async {
    if (_callUrl.isEmpty) {
      final controller = TextEditingController(text: _callUrl);
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('URL ruang LiveKit'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'https://... (LiveKit room)',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: const Text('Simpan')),
          ],
        ),
      );
      if (result == null) return;
      await _saveCallUrl(result);
    }
    if (_callUrl.isEmpty) return;
    html.window.open(_callUrl, '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final home = _home;
    final projection = _Projection.of(_locations, home);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: const Icon(Icons.groups_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Komunitas Canapena', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      _loading ? 'memuat…' : '${_members.length} anggota · ${_locations.length} lokasi aktif',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _toggleGps,
                icon: Icon(_gpsEnabled ? Icons.gps_fixed : Icons.gps_not_fixed, size: 18),
                label: Text(_gpsEnabled ? 'GPS aktif' : 'Aktifkan GPS'),
              ),
              OutlinedButton.icon(
                onPressed: _gpsEnabled ? _setHomeHere : null,
                icon: const Icon(Icons.home_outlined, size: 18),
                label: const Text('Tetapkan rumah yayasan'),
              ),
              FilledButton.tonalIcon(
                onPressed: _openCall,
                icon: const Icon(Icons.call, size: 18),
                label: const Text('Panggilan LiveKit'),
              ),
              if (home != null)
                Chip(
                  avatar: const Icon(Icons.home, size: 16),
                  label: Text(recordText(home.data, 'name')),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          Expanded(child: Center(child: Text(_error!)))
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, 260);
                return GestureDetector(
                  onTapDown: (details) => _handleTap(details.localPosition, size, projection),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CustomPaint(
                      size: size,
                      painter: _CommunityPainter(
                        locations: _locations,
                        home: home,
                        projection: projection,
                        selected: _selected,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _members.isEmpty
                ? const Center(child: Text('Belum ada anggota terdaftar.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _members.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final member = _members[index];
                      final name = '${member['name'] ?? member['semut_id'] ?? '-'}';
                      final location = _locationFor(name);
                      final atHome = _isHome(location);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: atHome ? scheme.tertiaryContainer : scheme.secondaryContainer,
                            foregroundColor: atHome ? scheme.onTertiaryContainer : scheme.onSecondaryContainer,
                            child: Icon(atHome ? Icons.home : Icons.location_on, size: 20),
                          ),
                          title: Text(name),
                          subtitle: Text(
                            [
                              '${member['role_code'] ?? '-'}',
                              if (location != null) _locationLabel(location) else 'di rumah yayasan',
                              if (location != null && (location.data['active'] == true || recordText(location.data, 'active') == 'true')) 'GPS aktif',
                            ].join(' · '),
                          ),
                          onTap: () {
                            if (location != null) _showMember(location);
                          },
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

class _Projection {
  const _Projection(this.south, this.north, this.west, this.east);

  final double south;
  final double north;
  final double west;
  final double east;

  factory _Projection.of(List<LocalRecord> locations, LocalRecord? home) {
    final points = <({double lat, double lng})>[];
    for (final record in locations) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat != null && lng != null) points.add((lat: lat, lng: lng));
    }
    final hLat = recordNumber(home?.data ?? const {}, 'lat');
    final hLng = recordNumber(home?.data ?? const {}, 'lng');
    if (hLat != null && hLng != null) points.add((lat: hLat, lng: hLng));
    if (points.isEmpty) return const _Projection(-8.20, -8.10, 113.65, 113.75);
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
    final latPad = (north - south) * 0.25;
    final lngPad = (east - west) * 0.25;
    return _Projection(south - latPad, north + latPad, west - lngPad, east + lngPad);
  }

  Offset project(double lat, double lng, Size size, {double padding = 24}) {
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

class _CommunityPainter extends CustomPainter {
  const _CommunityPainter({
    required this.locations,
    required this.home,
    required this.projection,
    required this.selected,
  });

  final List<LocalRecord> locations;
  final LocalRecord? home;
  final _Projection projection;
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

    if (home != null) {
      final lat = recordNumber(home!.data, 'lat');
      final lng = recordNumber(home!.data, 'lng');
      if (lat != null && lng != null) {
        final offset = projection.project(lat, lng, size);
        final house = Paint()..color = const Color(0xFFB45309);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: offset, width: 22, height: 22),
            const Radius.circular(4),
          ),
          house,
        );
        final roof = Paint()..color = const Color(0xFF7C2D12);
        final path = Path()
          ..moveTo(offset.dx - 13, offset.dy - 11)
          ..lineTo(offset.dx, offset.dy - 22)
          ..lineTo(offset.dx + 13, offset.dy - 11)
          ..close();
        canvas.drawPath(path, roof);
      }
    }

    final marker = Paint()..color = const Color(0xFF2563EB);
    for (final record in locations) {
      final lat = recordNumber(record.data, 'lat');
      final lng = recordNumber(record.data, 'lng');
      if (lat == null || lng == null) continue;
      final offset = projection.project(lat, lng, size);
      canvas.drawCircle(offset, 8, marker);
      canvas.drawCircle(offset, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _CommunityPainter oldDelegate) =>
      oldDelegate.locations != locations || oldDelegate.home != home || oldDelegate.selected != selected;
}
