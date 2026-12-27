import 'package:flutter/material.dart';
import 'auth_pages.dart';
import 'beranda_page.dart';
import 'core.dart';
import 'riwayat_page.dart';

// Menu bawah sama untuk kedua role: Beranda dan Riwayat
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final profile = sb.from('users').select('role, employees(full_name)').eq('id', sb.auth.currentUser!.id).single();
  int tab = 0;

  Future<void> logout() async {
    await sb.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: profile,
        builder: (context, s) {
          if (!s.hasData) {
            return Scaffold(
              body: Center(
                child: s.hasError
                    ? FilledButton(onPressed: logout, child: const Text('Gagal memuat profil. Logout'))
                    : const CircularProgressIndicator(),
              ),
            );
          }
          final isAdmin = s.data!['role'] == 'admin';
          final emp = s.data!['employees'];
          final nama = isAdmin || emp == null ? 'Admin' : emp['full_name'] as String;
          return Scaffold(
            appBar: AppBar(
              title: Text(tab == 0 ? 'Halo, $nama' : 'Riwayat Presensi'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    if (await confirm(context, 'Yakin logout?')) await logout();
                  },
                ),
              ],
            ),
            body: tab == 0 ? BerandaPage(isAdmin: isAdmin) : RiwayatPage(isAdmin: isAdmin),
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home), label: 'Beranda'),
                NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
              ],
            ),
          );
        },
      );
}
