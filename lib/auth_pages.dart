import 'package:flutter/material.dart';
import 'core.dart';
import 'home_page.dart';

void keBeranda(BuildContext context) => Navigator.pushAndRemoveUntil(
    context, MaterialPageRoute(builder: (_) => const HomePage()), (route) => false);

String? wajib(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;
String? cekEmail(String? v) => (v != null && v.contains('@')) ? null : 'Email tidak valid';
String? cekPassword(String? v) => (v != null && v.length >= 6) ? null : 'Minimal 6 karakter';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  Future<void> login() async {
    if (!form.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await sb.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      if (mounted) keBeranda(context);
    } catch (e) {
      if (mounted) snack(context, e);
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Form(
          key: form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            const SizedBox(height: 48),
            const Text('Selamat Datang!', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const Text('Silakan masuk ke akun Anda.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            const SizedBox(height: 12),
            TextFormField(controller: email, validator: cekEmail, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextFormField(controller: password, validator: cekPassword, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 20),
            FilledButton(onPressed: loading ? null : login, child: const Text('Masuk')),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage())),
              child: const Text('Belum punya akun? Daftar'),
            ),
          ]),
        ),
      );
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final form = GlobalKey<FormState>();
  final nama = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final divisions = sb.from('divisions').select().order('name');
  int? divisionId;
  bool loading = false;

  Future<void> daftar() async {
    if (!form.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await sb.auth.signUp(
        email: email.text.trim(),
        password: password.text,
        data: {'full_name': nama.text.trim(), 'division_id': divisionId},
      );
      if (mounted) keBeranda(context);
    } catch (e) {
      if (mounted) {
        snack(context, e);
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    nama.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Form(
          key: form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            const SizedBox(height: 48),
            const Text('Buat Akun', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const Text('Daftar sebagai karyawan.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            const SizedBox(height: 12),
            TextFormField(controller: nama, validator: wajib, decoration: const InputDecoration(labelText: 'Nama lengkap')),
            const SizedBox(height: 12),
            TextFormField(controller: email, validator: cekEmail, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            FutureBuilder(
              future: divisions,
              builder: (context, s) => DropdownButtonFormField<int>(
                initialValue: divisionId,
                decoration: const InputDecoration(labelText: 'Divisi'),
                validator: (v) => v == null ? 'Pilih divisi' : null,
                items: [for (final d in s.data ?? []) DropdownMenuItem(value: d['id'] as int, child: Text(d['name']))],
                onChanged: (v) => divisionId = v,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: password, validator: cekPassword, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 20),
            FilledButton(onPressed: loading ? null : daftar, child: const Text('Daftar')),
          ]),
        ),
      );
}
