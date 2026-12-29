import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'core.dart';

class PresensiPage extends StatefulWidget {
  final String type;
  final int? shiftId; // diisi saat pulang, tidak bisa diganti
  const PresensiPage({super.key, required this.type, this.shiftId});
  @override
  State<PresensiPage> createState() => _PresensiPageState();
}

class _PresensiPageState extends State<PresensiPage> {
  List<Map<String, dynamic>> shifts = [], offices = [];
  late int? shiftId = widget.shiftId;
  Map<String, dynamic>? office;
  Position? pos;
  String? gpsError;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    try {
      shifts = await sb.from('shifts').select().order('start_time');
      offices = await sb.from('office_locations').select().order('name');
    } catch (e) {
      if (mounted) snack(context, e);
    }
    await cekLokasi();
  }

  Future<void> cekLokasi() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      gpsError = null;
      pos = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'Aktifkan GPS dulu';
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        throw 'Izin lokasi ditolak. Aktifkan di pengaturan aplikasi';
      }
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 20)),
      );
    } catch (e) {
      gpsError = '$e';
    }
    if (mounted) setState(() => loading = false);
  }

  double? get jarak => pos == null || office == null
      ? null
      : Geolocator.distanceBetween(pos!.latitude, pos!.longitude, office!['latitude'], office!['longitude']);

  String get pesan {
    if (loading) return 'Mencari lokasi...';
    if (gpsError != null) return gpsError!;
    if (shifts.isEmpty || offices.isEmpty) return 'Shift atau lokasi kantor belum ada. Hubungi admin';
    if (pos!.isMocked) return 'GPS tiruan ditolak';
    if (pos!.accuracy > 15) return 'Sinyal GPS lemah (akurasi ${pos!.accuracy.round()} m)';
    if (shiftId == null || office == null) return 'Pilih shift dan lokasi kantor';
    if (jarak! > office!['radius_m']) return 'Di luar area kantor (${jarak!.round()} m)';
    return 'Di area kantor (${jarak!.round()} m, akurasi ${pos!.accuracy.round()} m)';
  }

  bool get boleh => !loading && pesan.startsWith('Di area');

  Future<void> kirim() async {
    setState(() => loading = true);
    try {
      await sb.rpc('presensi', params: {
        'p_type': widget.type,
        'p_shift': shiftId,
        'p_office': office!['id'],
        'p_lat': pos!.latitude,
        'p_lng': pos!.longitude,
        'p_accuracy': pos!.accuracy,
        'p_mocked': pos!.isMocked,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        snack(context, e);
        setState(() => loading = false);
      }
    }
  }

  Widget cek(String teks, bool ok) => Card(
        child: ListTile(title: Text(teks), trailing: Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? Colors.green : Colors.red)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.type == 'masuk' ? 'Presensi Masuk' : 'Presensi Pulang')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          DropdownButtonFormField<int>(
            key: ValueKey(shifts.length),
            initialValue: shifts.any((s) => s['id'] == shiftId) ? shiftId : null,
            decoration: const InputDecoration(labelText: 'Shift'),
            items: [for (final s in shifts) DropdownMenuItem(value: s['id'] as int, child: Text(s['name']))],
            onChanged: widget.shiftId != null ? null : (v) => setState(() => shiftId = v),
          ),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Lokasi Kantor'),
            items: [for (final o in offices) DropdownMenuItem(value: o['id'] as int, child: Text(o['name']))],
            onChanged: (v) => setState(() => office = offices.firstWhere((o) => o['id'] == v)),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Icon(boleh ? Icons.location_on : Icons.location_off, size: 56, color: boleh ? Colors.green : Colors.red),
                const SizedBox(height: 12),
                Text(pesan, textAlign: TextAlign.center),
              ]),
            ),
          ),
          if (pos != null) cek('Akurasi GPS: ${pos!.accuracy.round()} m (maks. 15 m)', pos!.accuracy <= 15),
          if (jarak != null) cek('Jarak ke kantor: ${jarak!.round()} m (maks. ${office!['radius_m']} m)', jarak! <= office!['radius_m']),
          const SizedBox(height: 24),
          FilledButton(onPressed: boleh ? kirim : null, child: const Text('Kirim Presensi')),
          OutlinedButton(onPressed: loading ? null : cekLokasi, child: const Text('Periksa Ulang Lokasi')),
        ]),
      );
}
