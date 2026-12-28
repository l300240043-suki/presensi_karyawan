import 'package:flutter/material.dart';
import 'core.dart';
import 'master_pages.dart';
import 'presensi_page.dart';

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
    Widget angka(String label, int n) => Card(child: ListTile(title: Text(label), trailing: Text('$n', style: const TextStyle(fontSize: 22))));
    return [
      angka('Total presensi', rows.length),
      for (final e in statusLabel.entries) angka(e.value, rows.where((r) => r['status'] == e.key).length),
      const Divider(),
      menu('Shift', Icons.schedule, const ShiftPage()),
      menu('Lokasi Kantor', Icons.location_city, const OfficePage()),
      menu('Divisi', Icons.apartment, const SimpleListPage(title: 'Divisi', table: 'divisions', field: 'name')),
      menu('Data Karyawan', Icons.people, const SimpleListPage(title: 'Data Karyawan', table: 'employees', field: 'full_name')),
    ];
  }

  List<Widget> karyawan(List<Map<String, dynamic>> rows) {
    final today = rows.isEmpty ? null : rows.first;
    String jam(String type) {
      for (final r in today?['attendance_records'] ?? []) {
        if (r['type'] == type) return jamWib(r['time']);
      }
      return '--:--';
    }

    return [
      Card(
        child: ListTile(
          title: Text('Masuk: ${jam('masuk')}\nPulang: ${jam('pulang')}'),
          subtitle: Text(today == null ? 'Belum presensi hari ini' : statusLabel[today['status']]!),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: today == null ? () => buka(const PresensiPage(type: 'masuk')) : null,
        child: const Text('Presensi Masuk'),
      ),
      FilledButton.tonal(
        onPressed: today?['status'] == 'belum_lengkap'
            ? () => buka(PresensiPage(type: 'pulang', shiftId: today!['shift_id']))
            : null,
        child: const Text('Presensi Pulang'),
      ),
    ];
  }
}
