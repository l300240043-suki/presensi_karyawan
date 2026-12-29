import 'package:flutter/material.dart';
import 'core.dart';
import 'master_pages.dart';
import 'presensi_page.dart';
import 'riwayat_page.dart';
import 'theme.dart';

class BerandaPage extends StatefulWidget {
  final bool isAdmin;
  const BerandaPage({super.key, required this.isAdmin});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late Future<List<Map<String, dynamic>>> data = load();

  // Karyawan: hanya miliknya (dibatasi RLS). Admin: semua.
  Future<List<Map<String, dynamic>>> load() {
    var q = sb.from('daily_attendances').select('status, shift_id, date, attendance_records(type, time)');
    if (!widget.isAdmin) q = q.eq('date', todayWib());
    return q;
  }

  Future<void> buka(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {
      data = load();
    });
  }

  Widget menu(String text, IconData icon, Widget page) => Card(
        child: ListTile(leading: Icon(icon), title: Text(text), trailing: const Icon(Icons.chevron_right), onTap: () => buka(page)),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, s) {
          if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          return ListView(padding: const EdgeInsets.all(16), children: widget.isAdmin ? admin(s.data!) : karyawan(s.data!));
        },
      );

  // Ringkasan admin (F5)
  List<Widget> admin(List<Map<String, dynamic>> rows) {
    Widget kotak(String label, int n) => Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label),
              Text('$n', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            ]),
          ),
        );
    return [
      FilledButton.icon(
        icon: const Icon(Icons.fact_check),
        label: const Text('Verifikasi Presensi'),
        onPressed: () => buka(Scaffold(appBar: AppBar(title: const Text('Verifikasi Presensi')), body: const RiwayatPage(isAdmin: true))),
      ),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 2,
        childAspectRatio: 1.7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          kotak('Total', rows.length),
          for (final e in statusLabel.entries) kotak(e.value, rows.where((r) => r['status'] == e.key).length),
        ],
      ),
      const SizedBox(height: 8),
      menu('Data Karyawan', Icons.badge, const SimpleListPage(title: 'Data Karyawan', table: 'employees', field: 'full_name')),
      menu('Shift Kerja', Icons.schedule, const ShiftPage()),
      menu('Lokasi Kantor', Icons.location_city, const OfficePage()),
      menu('Divisi', Icons.apartment, const SimpleListPage(title: 'Divisi', table: 'divisions', field: 'name')),
    ];
  }

  List<Widget> karyawan(List<Map<String, dynamic>> rows) {
    final today = rows.isEmpty ? null : rows.first;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Status Presensi Hari Ini: ${today == null ? 'Belum presensi' : statusLabel[today['status']]}'),
            const SizedBox(height: 8),
            JamMasukPulang(records: today?['attendance_records'] ?? []),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: FilledButton(
            onPressed: today == null ? () => buka(const PresensiPage(type: 'masuk')) : null,
            child: const Text('Presensi Masuk'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.tonal(
            onPressed: today?['status'] == 'belum_lengkap'
                ? () => buka(PresensiPage(type: 'pulang', shiftId: today!['shift_id']))
                : null,
            child: const Text('Presensi Pulang'),
          ),
        ),
      ]),
    ];
  }
}
