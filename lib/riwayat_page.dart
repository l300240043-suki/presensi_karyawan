import 'package:flutter/material.dart';
import 'core.dart';
import 'detail_page.dart';
import 'theme.dart';

class RiwayatPage extends StatefulWidget {
  final bool isAdmin;
  const RiwayatPage({super.key, required this.isAdmin});
  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  late Future<List<Map<String, dynamic>>> data = load();
  String cari = '';

  Future<List<Map<String, dynamic>>> load() => sb
      .from('daily_attendances')
      .select('*, employees(full_name), shifts(name), attendance_records(*, office_locations(name, latitude, longitude, radius_m))')
      .order('date', ascending: false);

  @override
  Widget build(BuildContext context) => Column(children: [
        SearchBox(onChanged: (v) => setState(() => cari = v)),
        Expanded(
          child: AsyncList(
            future: data,
            where: (r) => '${r['employees']?['full_name']} ${r['date']} ${statusLabel[r['status']]}'.toLowerCase().contains(cari),
            item: (r) => Card(
              child: InkWell(
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(row: r, isAdmin: widget.isAdmin)));
                  if (mounted) setState(() {
      data = load();
    });
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text(widget.isAdmin ? '${r['employees']?['full_name']}\n${r['date']}' : '${r['date']}')),
                      Text(statusLabel[r['status']]!,
                          style: TextStyle(color: r['status'] == 'ditolak' ? Colors.red : biru, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 8),
                    JamMasukPulang(records: r['attendance_records']),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]);
}
