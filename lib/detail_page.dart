import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'core.dart';

class DetailPage extends StatelessWidget {
  final Map<String, dynamic> row;
  final bool isAdmin;
  const DetailPage({super.key, required this.row, required this.isAdmin});

  Future<void> verifikasi(BuildContext context, bool setuju, [String? alasan]) async {
    try {
      await sb.rpc('verifikasi', params: {'p_id': row['id'], 'p_setuju': setuju, 'p_alasan': alasan});
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) snack(context, e);
    }
  }

  Future<void> tolak(BuildContext context) async {
    var alasan = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Tolak Presensi'),
        content: TextField(onChanged: (v) => alasan = v, decoration: const InputDecoration(labelText: 'Alasan (wajib)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (alasan.trim().isNotEmpty) Navigator.pop(d, true);
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) await verifikasi(context, false, alasan);
  }

  // Titik presensi pada peta (F6)
  Widget catatan(Map<String, dynamic> r) {
    final user = LatLng(r['latitude'], r['longitude']);
    final o = r['office_locations'];
    final kantor = LatLng(o['latitude'], o['longitude']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      Text('${r['type'] == 'masuk' ? 'Masuk' : 'Pulang'}: ${jamWib(r['time'])} - ${o['name']}'),
      Text('${r['latitude']}, ${r['longitude']} (akurasi ${(r['accuracy'] as num).round()} m)'),
      SizedBox(
        height: 220,
        child: FlutterMap(
          options: MapOptions(initialCenter: user, initialZoom: 18),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.presensi_karyawan',
            ),
            CircleLayer(circles: [
              CircleMarker(point: kantor, radius: (o['radius_m'] as num).toDouble(), useRadiusInMeter: true, color: const Color(0x3300288E)),
            ]),
            MarkerLayer(markers: [Marker(point: user, child: const Icon(Icons.location_on, color: Colors.red, size: 30))]),
            const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
          ],
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detail Presensi')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${row['employees']?['full_name']}', style: Theme.of(context).textTheme.titleLarge),
            Text('${row['date']} - ${row['shifts']?['name']}'),
            Text(statusLabel[row['status']]!),
            if (row['rejection_reason'] != null) Text('Alasan: ${row['rejection_reason']}'),
            for (final r in row['attendance_records']) catatan(r),
            if (isAdmin && row['status'] == 'menunggu') ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  if (await confirm(context, 'Setujui presensi ini?') && context.mounted) await verifikasi(context, true);
                },
                child: const Text('Setujui'),
              ),
              OutlinedButton(onPressed: () => tolak(context), child: const Text('Tolak')),
            ],
          ]),
        ),
      );
}
