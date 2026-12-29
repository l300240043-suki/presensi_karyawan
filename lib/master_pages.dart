import 'package:flutter/material.dart';
import 'core.dart';

// Daftar baca saja + pencarian (data referensi, F4)
class SimpleListPage extends StatefulWidget {
  final String title, table, field;
  const SimpleListPage({super.key, required this.title, required this.table, required this.field});
  @override
  State<SimpleListPage> createState() => _SimpleListPageState();
}

class _SimpleListPageState extends State<SimpleListPage> {
  late final data = sb.from(widget.table).select().order(widget.field);
  String cari = '';
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Column(children: [
          SearchBox(onChanged: (v) => setState(() => cari = v)),
          Expanded(
            child: AsyncList(
              future: data,
              where: (r) => '${r[widget.field]}'.toLowerCase().contains(cari),
              item: (r) => Card(
                child: ListTile(
                  title: Text(r[widget.field]),
                  subtitle: r['email'] == null ? null : Text(r['email']),
                  onTap: widget.table != 'divisions'
                      ? null
                      : () => Navigator.push(context, MaterialPageRoute(builder: (_) => DivisiKaryawanPage(divisi: r))),
                ),
              ),
            ),
          ),
        ]),
      );
}

class Field {
  final String key, label;
  final String? Function(String) check;
  const Field(this.key, this.label, this.check);
}

String? isi(String v) => v.isEmpty ? 'Wajib diisi' : null;
String? jam(String v) => RegExp(r'^([01]\d|2[0-3]):[0-5]\d(:00)?$').hasMatch(v) ? null : 'Format 08:00';
String? Function(String) angka(num min, num max) => (v) {
      final n = num.tryParse(v);
      return n == null || n < min || n > max ? 'Isi angka $min sampai $max' : null;
    };

class ShiftPage extends StatelessWidget {
  const ShiftPage({super.key});
  @override
  Widget build(BuildContext context) => const CrudPage(title: 'Shift', table: 'shifts', fields: [
        Field('name', 'Nama shift', isi),
        Field('start_time', 'Jam masuk (08:00)', jam),
        Field('end_time', 'Jam pulang (16:00)', jam),
      ]);
}

class OfficePage extends StatelessWidget {
  const OfficePage({super.key});
  @override
  Widget build(BuildContext context) => CrudPage(title: 'Lokasi Kantor', table: 'office_locations', fields: [
        const Field('name', 'Nama kantor', isi),
        Field('latitude', 'Latitude', angka(-90, 90)),
        Field('longitude', 'Longitude', angka(-180, 180)),
        Field('radius_m', 'Radius (meter)', angka(1, 15)),
      ]);
}

// CRUD dipakai bersama untuk dua data master (F2)
class CrudPage extends StatefulWidget {
  final String title, table;
  final List<Field> fields;
  const CrudPage({super.key, required this.title, required this.table, required this.fields});
  @override
  State<CrudPage> createState() => _CrudPageState();
}

class _CrudPageState extends State<CrudPage> {
  late Future<List<Map<String, dynamic>>> data = load();
  Future<List<Map<String, dynamic>>> load() => sb.from(widget.table).select().order('name');
  void refresh() => setState(() {
      data = load();
    });

  Future<void> edit([Map<String, dynamic>? row]) async {
    final form = GlobalKey<FormState>();
    final values = {for (final f in widget.fields) f.key: '${row?[f.key] ?? ''}'};
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('${row == null ? 'Tambah' : 'Ubah'} ${widget.title}'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(children: [
              for (final f in widget.fields)
                TextFormField(
                  initialValue: values[f.key],
                  decoration: InputDecoration(labelText: f.label),
                  validator: (v) => f.check((v ?? '').trim()),
                  onChanged: (v) => values[f.key] = v,
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (!form.currentState!.validate()) return;
              final body = values.map((k, v) => MapEntry(k, v.trim()));
              try {
                if (row == null) {
                  await sb.from(widget.table).insert(body);
                } else {
                  await sb.from(widget.table).update(body).eq('id', row['id']);
                }
                if (d.mounted) Navigator.pop(d);
              } catch (e) {
                if (mounted) snack(context, e);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (mounted) refresh();
  }

  Future<void> hapus(Map<String, dynamic> row) async {
    if (!await confirm(context, 'Hapus ${row['name']}?')) return;
    try {
      await sb.from(widget.table).delete().eq('id', row['id']);
      if (mounted) refresh();
    } catch (e) {
      if (mounted) snack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        floatingActionButton: FloatingActionButton(onPressed: edit, child: const Icon(Icons.add)),
        body: AsyncList(
          future: data,
          item: (r) => Card(
            child: ListTile(
              title: Text(r['name']),
              subtitle: Text(widget.fields.skip(1).map((f) => '${r[f.key]}').join(' | ')),
              onTap: () => edit(r),
              trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => hapus(r)),
            ),
          ),
        ),
      );
}

class DivisiKaryawanPage extends StatelessWidget {
  final Map<String, dynamic> divisi;
  const DivisiKaryawanPage({super.key, required this.divisi});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(divisi['name'])),
        body: AsyncList(
          future: sb.from('employees').select().eq('division_id', divisi['id']).order('full_name'),
          item: (k) => Card(
            child: ListTile(title: Text(k['full_name']), subtitle: Text(k['email'])),
          ),
        ),
      );
}