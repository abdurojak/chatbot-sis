import 'package:chatbot/component/app_loading_button.dart';
import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/component/authentication.dart';
import 'package:chatbot/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class GuardianOtpScreen extends StatefulWidget {
  const GuardianOtpScreen({super.key, this.nim, this.client});

  final String? nim;
  final http.Client? client;

  @override
  State<GuardianOtpScreen> createState() => _GuardianOtpScreenState();
}

class _GuardianOtpScreenState extends State<GuardianOtpScreen> {
  static const _codeLength = 6;
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();
  final _otpInputKey = GlobalKey<EditableTextState>();
  int _activeIndex = 0;
  bool _verifying = false;
  String? _error;

  String get _nim => widget.nim?.trim() ?? '';

  @override
  void dispose() {
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_verifying || _nim.isEmpty) return;
    if (_otpController.text.length != _codeLength) {
      setState(() => _error = 'Masukkan kode OTP 6 digit.');
      _otpInputKey.currentState?.requestKeyboard();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final result = await AuthService.verifyGuardianOtp(
        nim: _nim,
        otpCode: _otpController.text,
        client: widget.client,
      );
      if (!mounted) return;
      final session = result.session;
      if (session == null) {
        setState(() => _error = result.message);
        return;
      }
      await AuthStorage.saveVerifiedGuardianSession(session);
      if (!mounted) return;
      AppThemeController.instance.updatePrimaryColor(session.color);
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Verifikasi belum bisa diselesaikan. Silakan coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _pasteOtp() async {
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || _verifying) return;
    final code = clipboard?.text?.trim() ?? '';
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(
        () => _error = 'Salin kode OTP 6 digit dari WhatsApp terlebih dahulu.',
      );
      return;
    }
    _otpController.value = TextEditingValue(
      text: code,
      selection: const TextSelection.collapsed(offset: _codeLength),
    );
    setState(() {
      _activeIndex = code.length;
      _error = null;
    });
  }

  TextEditingValue _applyKeyboardEdit(
    TextEditingValue previous,
    TextEditingValue next,
  ) {
    final oldCode = previous.text;
    final incoming = next.text;
    if (incoming == oldCode) return previous;

    var code = oldCode;
    var active = _activeIndex.clamp(0, oldCode.length);

    // Android edits at the end of the backing field. Apply that edit at the
    // selected visual box and keep the platform caret at the end.
    if (incoming.isEmpty) {
      code = '';
      active = 0;
    } else if (oldCode.startsWith(incoming)) {
      final count = oldCode.length - incoming.length;
      final deletingFromEnd = active == oldCode.length;
      final start = deletingFromEnd ? active - count : active;
      code = oldCode.replaceRange(
        start,
        (start + count).clamp(start, oldCode.length),
        '',
      );
      active = deletingFromEnd ? start : (start - 1).clamp(0, code.length);
    } else if (incoming.startsWith(oldCode)) {
      final digits = incoming.substring(oldCode.length);
      if (digits.length == _codeLength) {
        code = digits;
        active = code.length;
      } else {
        for (var i = 0; i < digits.length && active < _codeLength; i++) {
          final end = active < code.length ? active + 1 : active;
          code = code.replaceRange(active, end, digits[i]);
          active++;
        }
      }
    } else {
      code = incoming.length > _codeLength
          ? incoming.substring(0, _codeLength)
          : incoming;
      active = code.length;
    }

    setState(() {
      _activeIndex = active;
      _error = null;
    });
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemePalette.surfaceAlt,
      appBar: AppBar(
        title: const Text('Verifikasi OTP Orang Tua'),
        backgroundColor: AppThemePalette.topBar,
        foregroundColor: AppThemePalette.onPrimary(AppThemePalette.topBar),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                margin: EdgeInsets.zero,
                color: AppThemePalette.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: AppThemePalette.divider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppThemePalette.accentAvatar,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.mark_chat_unread_outlined,
                            color: AppThemePalette.textPrimary,
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Cek WhatsApp orang tua',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppThemePalette.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _nim.isEmpty
                            ? 'NIM tidak tersedia. Kembali ke halaman pengajuan akun.'
                            : 'Masukkan kode verifikasi 6 digit dari pesan SIS.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppThemePalette.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      if (_nim.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _buildStudentInfo(),
                        const SizedBox(height: 22),
                        const Text(
                          'Kode OTP',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        _buildOtpInput(),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _verifying ? null : _pasteOtp,
                            icon: const Icon(Icons.content_paste, size: 17),
                            label: const Text('Tempel kode'),
                          ),
                        ),
                      ],
                      if (_error case final error?) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppLoadingButton(
                        label: _nim.isEmpty ? 'Kembali' : 'Verifikasi OTP',
                        loadingLabel: 'Memverifikasi...',
                        onPressed: _nim.isEmpty
                            ? () => Navigator.pop(context)
                            : _verify,
                        isLoading: _verifying,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppThemePalette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.badge_outlined, color: AppThemePalette.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NIM mahasiswa',
                  style: TextStyle(color: AppThemePalette.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(_nim, style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpInput() {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: Semantics(
                label: 'Kode OTP 6 digit',
                child: EditableText(
                  key: _otpInputKey,
                  controller: _otpController,
                  focusNode: _otpFocus,
                  readOnly: _verifying,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 22),
                  cursorColor: AppThemePalette.primary,
                  backgroundCursorColor: AppThemePalette.divider,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    TextInputFormatter.withFunction(_applyKeyboardEdit),
                  ],
                  autofillHints: const [AutofillHints.oneTimeCode],
                  onSubmitted: (_) => _verify(),
                ),
              ),
            ),
          ),
        ),
        ExcludeSemantics(
          child: AnimatedBuilder(
            animation: Listenable.merge([_otpController, _otpFocus]),
            builder: (context, _) {
              final code = _otpController.text;
              final selectedIndex = _activeIndex.clamp(0, _codeLength - 1);
              return Row(
                children: [
                  for (var index = 0; index < _codeLength; index++) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _buildDigitBox(
                        index: index,
                        code: code,
                        selected: _otpFocus.hasFocus && index == selectedIndex,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDigitBox({
    required int index,
    required String code,
    required bool selected,
  }) {
    return GestureDetector(
      key: ValueKey('guardian-otp-digit-$index'),
      behavior: HitTestBehavior.opaque,
      onTap: _verifying
          ? null
          : () {
              setState(() => _activeIndex = index.clamp(0, code.length));
              _otpController.selection = TextSelection.collapsed(
                offset: code.length,
              );
              _otpInputKey.currentState?.requestKeyboard();
            },
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppThemePalette.accentAvatar
              : AppThemePalette.fieldFill,
          border: Border.all(
            color: selected ? AppThemePalette.primary : AppThemePalette.divider,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          index < code.length ? code[index] : '–',
          style: TextStyle(
            color: index < code.length
                ? AppThemePalette.textPrimary
                : AppThemePalette.textTertiary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
