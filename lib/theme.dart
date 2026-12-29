import 'package:flutter/material.dart';
import 'core.dart';

const biru = Color(0xFF00288E);
const latar = Color(0xFFF9F9FF);
const isian = Color(0xFFF1F3FF);

final _bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: biru).copyWith(primary: biru, surface: latar),
  scaffoldBackgroundColor: latar,
  appBarTheme: const AppBarTheme(backgroundColor: latar),
  cardTheme: CardThemeData(color: Colors.white, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
  inputDecorationTheme: const InputDecorationTheme(filled: true, fillColor: isian, border: OutlineInputBorder(borderSide: BorderSide.none)),
  filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: _bentuk)),
  outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), shape: _bentuk)),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white),
);

class JamMasukPulang extends StatelessWidget {
  final List records;
  const JamMasukPulang({super.key, required this.records});

  Widget _kotak(String label, String type) {
    final cocok = records.where((r) => r['type'] == type);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        color: isian,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label),
          Text(jamWib(cocok.isEmpty ? null : cocok.first['time']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      Row(children: [_kotak('Jam Masuk', 'masuk'), const SizedBox(width: 8), _kotak('Jam Pulang', 'pulang')]);
}
