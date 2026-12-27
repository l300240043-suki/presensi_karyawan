import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_pages.dart';
import 'core.dart';
import 'home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // GANTI dengan URL dan key dari main.dart lama kalian
  await Supabase.initialize(
    url: 'https://rwjucyuulllbpwyzfypj.supabase.co',
    publishableKey: 'sb_publishable_J_XN1tJbN2JRV3PKbeCd7A_M9XZyb-X',
  );
  runApp(MaterialApp(
    title: 'Presensi Karyawan',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF00288E)),
    // Sesi disimpan otomatis oleh Supabase (T4)
    home: sb.auth.currentSession == null ? const LoginPage() : const HomePage(),
  ));
}
