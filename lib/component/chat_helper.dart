import 'package:chatbot/component/krs_requirement_buble.dart';
import 'package:chatbot/component/authentication.dart';
import 'package:chatbot/convocation_screen.dart';
import 'package:chatbot/fill_krs.dart';
import 'package:chatbot/get_invoice.dart';
import 'package:chatbot/kpu_screen.dart';
import 'package:chatbot/login_screen.dart';
import 'package:chatbot/mbkm_exchange_screen.dart';
import 'package:chatbot/mbkm_outbound_screen.dart';
import 'package:chatbot/result_khs.dart';
import 'package:chatbot/result_krs.dart';
import 'package:chatbot/result_skpi.dart';
import 'package:chatbot/services/krs_service.dart';
import 'package:chatbot/services/session_service.dart';
import 'package:chatbot/transcript_screen.dart';
import 'package:chatbot/component/app_theme.dart';
import 'package:flutter/material.dart';

class BotActionHandle {
  static Future<bool> handle(
    BuildContext context, {
    required String payload,
    required Function(String) sendMessage,
    required Function(List<Widget>) addBotWidgets,
    WidgetBuilder? guardianHome,
  }) async {
    final readOnly = guardianHome != null;
    final session = readOnly
        ? await AuthStorage.loadVerifiedGuardianSession()
        : await SessionService.loadSession();
    final token = session?.token;
    final idLogin = session?.idLogin;

    Future<bool> requireLogin() async {
      if (token != null &&
          token.isNotEmpty &&
          idLogin != null &&
          idLogin.isNotEmpty) {
        return true;
      }

      if (!context.mounted) {
        return false;
      }

      final login = MaterialPageRoute<bool>(
        builder: (_) => LoginScreen(guardianHome: guardianHome),
      );
      if (readOnly) {
        return await Navigator.push(context, login) == true;
      }
      Navigator.push(context, login);
      return false;
    }

    if (readOnly && payload == 'Transaksi KRS') payload = 'Hasil KRS';

    switch (payload) {
      case 'Transaksi KRS':
        if (!await requireLogin()) {
          return true;
        }

        final currentToken = token!;
        final currentIdLogin = idLogin!;

        try {
          final response = await KrsService.getRequirements(
            idLogin: currentIdLogin,
            token: currentToken,
          );

          if (!context.mounted) return true;

          addBotWidgets([
            _botBubble('Berikut status persyaratan KRS kamu:'),
            const SizedBox(height: 12),
            KrsRequirementBubble(items: response.requirements),
          ]);

          final allPassed = response.requirements.every(
            (item) => item.status == 1,
          );

          if (allPassed) {
            addBotWidgets([
              _botBubble('Semua persyaratan terpenuhi.'),
              const SizedBox(height: 12),
              _botBubble('Mengalihkan ke halaman pengisian KRS...'),
            ]);

            await Future.delayed(const Duration(seconds: 1));

            if (!context.mounted) return true;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PengisianKrsPage(idSemester: response.idSemester),
              ),
            );
          } else {
            addBotWidgets([
              _botBubble('Masih ada persyaratan yang belum terpenuhi.'),
              const SizedBox(height: 12),
              _botBubble('Silakan lengkapi dulu sebelum isi KRS.'),
            ]);
          }
        } catch (_) {
          addBotWidgets([_botBubble('Gagal mengambil data persyaratan KRS.')]);
        }

        return true;

      case 'Hasil KRS':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HasilKrsPage(showSchedule: readOnly),
          ),
        );
        return true;

      case 'Hasil KHS':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HasilKhsPage()),
        );
        return true;

      case 'Hasil SKPI':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => HasilSkpiPage(readOnly: readOnly)),
        );
        return true;

      case 'Transaksi SKPI':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => HasilSkpiPage(readOnly: readOnly)),
        );
        return true;

      case 'Transaksi Transkrip':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TranscriptPage()),
        );
        return true;

      case 'Hasil Transkrip':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TranscriptPage()),
        );
        return true;

      case 'Hasil Kartu Peserta Ujian':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ExamSlipPage()),
        );
        return true;

      case 'Transaksi Kartu Peserta Ujian':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ExamSlipPage()),
        );
        return true;

      case 'Transaksi MB Outbound Non PT':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MbkmOutboundPage(readOnly: readOnly),
          ),
        );
        return true;

      case 'Hasil MB Outbound Non PT':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MbkmOutboundPage(readOnly: readOnly),
          ),
        );
        return true;

      case 'Hasil Pertukaran Mahasiswa':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MbkmExchangePage(readOnly: readOnly),
          ),
        );
        return true;

      case 'Transaksi Pembayaran':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => InvoicePage(readOnly: readOnly)),
        );
        return true;

      case 'Status Pembayaran':
        if (!await requireLogin()) {
          return true;
        }
        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => InvoicePage(readOnly: readOnly)),
        );
        return true;

      case 'Transaksi Wisuda':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConvocationPage(readOnly: readOnly),
          ),
        );
        return true;

      case 'Hasil Wisuda':
        if (!await requireLogin()) {
          return true;
        }

        if (!context.mounted) return true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConvocationPage(readOnly: readOnly),
          ),
        );
        return true;

      default:
        return false;
    }
  }

  static Widget _botBubble(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppThemePalette.soft(0.9),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(text, style: TextStyle(color: AppThemePalette.textPrimary)),
      ),
    );
  }
}
