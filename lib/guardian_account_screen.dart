import 'package:chatbot/component/app_loading_button.dart';
import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/guardian_otp_screen.dart';
import 'package:chatbot/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GuardianAccountScreen extends StatefulWidget {
  const GuardianAccountScreen({super.key, this.client});

  final http.Client? client;

  @override
  State<GuardianAccountScreen> createState() => _GuardianAccountScreenState();
}

class _GuardianAccountScreenState extends State<GuardianAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentPhoneController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _motherNameController = TextEditingController();
  final _guardianPhoneController = TextEditingController();
  DateTime? _birthDate;
  bool _isSubmitting = false;
  bool _sent = false;
  String? _nim;
  String? _feedback;

  @override
  void dispose() {
    _studentPhoneController.dispose();
    _birthDateController.dispose();
    _motherNameController.dispose();
    _guardianPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 18),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Pilih tanggal lahir mahasiswa',
      confirmText: 'Pilih tanggal',
      cancelText: 'Batal',
    );
    if (date == null || !mounted) return;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    setState(() {
      _birthDate = date;
      _birthDateController.text = '$day-$month-$year';
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting || _sent || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });

    try {
      final result = await AuthService.requestGuardianAccount(
        studentPhone: _studentPhoneController.text.trim(),
        studentBirthDate: _birthDate!,
        motherName: _motherNameController.text.trim(),
        guardianPhone: _guardianPhoneController.text.trim(),
        client: widget.client,
      );
      if (!mounted) return;
      setState(() {
        _sent = result.sent;
        _nim = result.nim;
        _feedback = result.sent
            ? 'Permintaan diterima. Gunakan kode OTP dari WhatsApp untuk memverifikasi akun wali.'
            : 'Permintaan gagal. Pastikan data sesuai dengan yang terdaftar di SIS.';
      });
      if (result.sent) await _openOtp();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedback =
            'Pengiriman belum bisa dikonfirmasi. Cek WhatsApp sebelum mencoba lagi.';
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openOtp() async {
    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GuardianOtpScreen(nim: _nim, client: widget.client),
      ),
    );
    if (verified == true && mounted) Navigator.pop(context, true);
  }

  String? _validatePhone(String? value) {
    return RegExp(r'^\+?[0-9]{8,15}$').hasMatch(value?.trim() ?? '')
        ? null
        : 'Masukkan nomor HP yang valid.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemePalette.surfaceAlt,
      appBar: AppBar(
        title: const Text('SIS Mobile Orang Tua'),
        backgroundColor: AppThemePalette.topBar,
        foregroundColor: AppThemePalette.onPrimary(AppThemePalette.topBar),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppThemePalette.surface,
                      border: Border.all(color: AppThemePalette.divider),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppThemePalette.shadow,
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _sent ? _buildConfirmation() : _buildForm(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final foreground = AppThemePalette.onPrimary(AppThemePalette.topBar);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppThemePalette.topBar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: foreground.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.badge_outlined, color: foreground),
          ),
          const SizedBox(height: 12),
          Text(
            'Dapatkan Akun Orang Tua',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Gunakan data yang terdaftar di SIS. Informasi akun dikirim lewat WhatsApp orang tua.',
            style: TextStyle(color: foreground.withAlpha(230), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final canEdit = !_isSubmitting;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle('Data mahasiswa'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _studentPhoneController,
            enabled: canEdit,
            validator: _validatePhone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: _field('Nomor HP mahasiswa', Icons.phone_iphone),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _birthDateController,
            enabled: canEdit,
            validator: (_) =>
                _birthDate == null ? 'Pilih tanggal lahir mahasiswa.' : null,
            readOnly: true,
            onTap: _pickBirthDate,
            decoration: _field(
              'Tanggal lahir mahasiswa',
              Icons.calendar_today_outlined,
              hint: 'Ketuk untuk memilih tanggal',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _motherNameController,
            enabled: canEdit,
            validator: (value) => (value?.trim().isEmpty ?? true)
                ? 'Masukkan nama ibu kandung.'
                : null,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _field('Nama ibu kandung', Icons.person_outline),
          ),
          const SizedBox(height: 14),
          Divider(color: AppThemePalette.divider),
          const SizedBox(height: 14),
          _sectionTitle('Kontak orang tua'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _guardianPhoneController,
            enabled: canEdit,
            validator: _validatePhone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: _field(
              'Nomor WhatsApp orang tua',
              Icons.chat_bubble_outline,
            ),
          ),
          if (_feedback case final message?) ...[
            const SizedBox(height: 16),
            _buildFeedback(message, Icons.info_outline),
          ],
          const SizedBox(height: 20),
          AppLoadingButton(
            label: 'Kirim lewat WhatsApp',
            loadingLabel: 'Mengirim permintaan...',
            icon: Icons.send_rounded,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Cek WhatsApp orang tua'),
        const SizedBox(height: 12),
        _buildFeedback(_feedback!, Icons.check_circle_outline_rounded),
        const SizedBox(height: 20),
        AppLoadingButton(
          label: 'Lanjut ke verifikasi OTP',
          isLoading: false,
          onPressed: _isSubmitting ? null : _openOtp,
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: TextStyle(
          color: AppThemePalette.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildFeedback(String message, IconData icon) {
    final color = _sent
        ? AppThemePalette.textPrimary
        : Theme.of(context).colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _sent ? AppThemePalette.surfaceAlt : color.withAlpha(16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: color, height: 1.4)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(String label, IconData icon, {String? hint}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppThemePalette.divider),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: AppThemePalette.fieldFill,
      border: border,
      enabledBorder: border,
      errorMaxLines: 2,
    );
  }
}
