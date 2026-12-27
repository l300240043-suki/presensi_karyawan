import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get sb => Supabase.instance.client;

const statusLabel = {
  'belum_lengkap': 'Belum Lengkap',
  'menunggu': 'Menunggu Verifikasi',
  'disetujui': 'Disetujui',
  'ditolak': 'Ditolak',
};

String jamWib(String? iso) {
  if (iso == null) return '--:--';
  final t = DateTime.parse(iso).toUtc().add(const Duration(hours: 7));
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} WIB';
}

String todayWib() =>
    DateTime.now().toUtc().add(const Duration(hours: 7)).toIso8601String().substring(0, 10);

void snack(BuildContext c, Object e) {
  final msg = e is PostgrestException
      ? (e.code == '23503' ? 'Data masih dipakai presensi, tidak bisa dihapus' : e.message)
      : e is AuthException ? e.message : '$e';
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext c, String text) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(content: Text(text), actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Ya')),
      ]),
    ) ?? false;

// Daftar dari database: loading, error, kosong (T3)
class AsyncList extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> future;
  final Widget Function(Map<String, dynamic>) item;
  final bool Function(Map<String, dynamic>)? where;
  const AsyncList({super.key, required this.future, required this.item, this.where});
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: future,
        builder: (context, s) {
          if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = where == null ? s.data! : s.data!.where(where!).toList();
          if (rows.isEmpty) return const Center(child: Text('Belum ada data'));
          return ListView(padding: const EdgeInsets.all(12), children: rows.map(item).toList());
        },
      );
}

class SearchBox extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const SearchBox({super.key, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          decoration: const InputDecoration(
              hintText: 'Cari...', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
          onChanged: (v) => onChanged(v.toLowerCase()),
        ),
      );
}
