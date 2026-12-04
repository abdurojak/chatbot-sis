import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/component/authentication.dart';
import 'package:chatbot/get_invoice.dart';
import 'package:chatbot/login_screen.dart';
import 'package:chatbot/models/auth_models.dart';
import 'package:chatbot/result_khs.dart';
import 'package:chatbot/result_krs.dart';
import 'package:chatbot/transcript_screen.dart';
import 'package:flutter/material.dart';

class GuardianHomeScreen extends StatefulWidget {
  const GuardianHomeScreen({super.key});

  @override
  State<GuardianHomeScreen> createState() => _GuardianHomeScreenState();
}

class _GuardianHomeScreenState extends State<GuardianHomeScreen> {
  late final Future<AuthSession?> _session =
      AuthStorage.loadVerifiedGuardianSession();
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await AuthStorage.clear();
      if (!mounted) return;
      AppThemeController.instance.updatePrimaryColor(null);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            guardianHome: (_) => const GuardianHomeScreen(),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal keluar. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthSession?>(
      future: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final session = snapshot.data;
        if (session == null ||
            !session.isGuardian ||
            session.token.trim().isEmpty ||
            session.idLogin.trim().isEmpty) {
          return LoginScreen(guardianHome: (_) => const GuardianHomeScreen());
        }

        return Scaffold(
          backgroundColor: AppThemePalette.background,
          appBar: AppBar(
            title: const Text('SIS Mobile Orang Tua'),
            backgroundColor: AppThemePalette.topBar,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: AppThemePalette.isDark ? 'Mode terang' : 'Mode gelap',
                icon: Icon(
                  AppThemePalette.isDark ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: () => AppThemeController.instance.updateDarkMode(
                  !AppThemePalette.isDark,
                ),
              ),
              IconButton(
                tooltip: 'Keluar',
                icon: const Icon(Icons.logout),
                onPressed: _isSigningOut ? null : _signOut,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                color: AppThemePalette.surface,
                child: ListTile(
                  leading: Icon(
                    Icons.school_outlined,
                    color: AppThemePalette.primary,
                  ),
                  title: Text(
                    session.studentName.trim().isEmpty
                        ? 'Data Mahasiswa'
                        : session.studentName,
                  ),
                  subtitle: session.nim.trim().isEmpty
                      ? null
                      : Text('NIM ${session.nim}'),
                ),
              ),
              const SizedBox(height: 16),
              _menu(
                'Hasil KRS dan Jadwal Kuliah',
                Icons.calendar_month_outlined,
                const HasilKrsPage(showSchedule: true),
              ),
              _menu('Hasil KHS', Icons.fact_check_outlined, const HasilKhsPage()),
              _menu(
                'Transkrip Nilai',
                Icons.description_outlined,
                const TranscriptPage(),
              ),
              _menu(
                'Tagihan dan Riwayat Pembayaran',
                Icons.receipt_long_outlined,
                const InvoicePage(readOnly: true),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _menu(String title, IconData icon, Widget page) {
    return Card(
      color: AppThemePalette.surface,
      child: ListTile(
        leading: Icon(icon, color: AppThemePalette.primary),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: _isSigningOut
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => page),
              ),
      ),
    );
  }
}
