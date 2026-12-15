import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/forgot_password_screen.dart';
import 'package:chatbot/guardian_account_screen.dart';
import 'package:chatbot/guardian_otp_screen.dart';
import 'package:chatbot/login_screen.dart';
import 'package:chatbot/otp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('guardian login opens the account access form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(guardianHome: (_) => const SizedBox.shrink()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Dapatkan Akun Orang Tua'), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Kode OTP'), findsNothing);
    expect(find.text('Nomor HP mahasiswa'), findsOneWidget);
    expect(find.text('Tanggal lahir mahasiswa'), findsOneWidget);
    expect(find.text('Nama ibu kandung'), findsOneWidget);
    expect(find.text('Nomor WhatsApp orang tua'), findsOneWidget);

    await tester.ensureVisible(find.text('Kirim lewat WhatsApp'));
    await tester.tap(find.text('Kirim lewat WhatsApp'));
    await tester.pump();

    expect(find.text('Masukkan nomor HP yang valid.'), findsNWidgets(2));
    expect(find.text('Pilih tanggal lahir mahasiswa.'), findsOneWidget);
    expect(find.text('Masukkan nama ibu kandung.'), findsOneWidget);
  });

  testWidgets(
    'successful guardian application opens OTP with the returned NIM',
    (tester) async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/get-ot-account');
        return http.Response(
          '{"status":200,"body":{"nim":"064100000001"}}',
          200,
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(home: GuardianAccountScreen(client: client)),
      );

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '081234567890');
      await tester.tap(fields.at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih tanggal'));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(2), 'Nama Contoh');
      await tester.ensureVisible(fields.at(3));
      await tester.enterText(fields.at(3), '089876543210');
      final submit = find.text('Kirim lewat WhatsApp');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Verifikasi OTP Orang Tua'), findsOneWidget);
      expect(find.text('064100000001'), findsOneWidget);
      expect(find.text('Kode OTP'), findsOneWidget);
      expect(find.byType(EditableText), findsOneWidget);
    },
  );

  testWidgets('LoginScreen scrolls when keyboard is visible', (tester) async {
    await _pumpWithKeyboard(tester, const LoginScreen());

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('guardian OTP boxes keep native backspace and digit editing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: GuardianOtpScreen(nim: '064100000001')),
    );
    expect(find.text('NIM mahasiswa'), findsOneWidget);
    expect(find.byType(EditableText), findsOneWidget);

    final firstBox = find.byKey(const ValueKey('guardian-otp-digit-0'));
    await tester.tap(firstBox);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.hide();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(firstBox);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.enterText('123456');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();

    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '1234');
    final emptyBox = find.byKey(const ValueKey('guardian-otp-digit-4'));
    expect(
      find.descendant(of: emptyBox, matching: find.text('–')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('guardian-otp-digit-1')));
    await tester.pump();
    expect(
      field.controller.selection,
      const TextSelection.collapsed(offset: 4),
    );
    double borderWidth(int index) {
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byKey(ValueKey('guardian-otp-digit-$index')),
          matching: find.byType(Container),
        ),
      );
      return ((box.decoration! as BoxDecoration).border! as Border).top.width;
    }

    expect(borderWidth(1), 2);
    expect(borderWidth(2), 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(field.controller.text, '134');
    expect(borderWidth(0), 2);

    tester.testTextInput.enterText('');
    tester.testTextInput.enterText('123456');
    await tester.pump();
    await tester.tap(firstBox);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(field.controller.text, '23456');
    expect(borderWidth(0), 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(field.controller.text, '3456');

    tester.testTextInput.enterText('');
    tester.testTextInput.enterText('123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('guardian-otp-digit-2')));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '12345',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await tester.pump();
    expect(field.controller.text, '12456');
    expect(borderWidth(2), 1);
    expect(borderWidth(1), 2);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '1245',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    await tester.pump();
    expect(field.controller.text, '1456');
    expect(borderWidth(0), 2);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '145',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.pump();
    expect(field.controller.text, '456');

    tester.testTextInput.enterText('');
    tester.testTextInput.enterText('123456');
    await tester.pump();
    await tester.tap(firstBox);
    const replacements = [
      '623456',
      '653456',
      '654456',
      '654356',
      '654326',
      '654321',
    ];
    for (var i = 0; i < replacements.length; i++) {
      final fromKeyboard = '${field.controller.text}${'654321'[i]}';
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: fromKeyboard,
          selection: TextSelection.collapsed(offset: fromKeyboard.length),
        ),
      );
      await tester.pump();
      expect(field.controller.text, replacements[i]);
      if (i < replacements.length - 1) {
        expect(
          field.controller.selection,
          const TextSelection.collapsed(offset: 6),
        );
        expect(borderWidth(i + 1), 2);
      }
    }
  });

  testWidgets('guardian birth date shows the confirmed calendar date', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GuardianAccountScreen()));
    final birthDateField = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.readOnly,
    );
    await tester.ensureVisible(birthDateField);
    await tester.tap(birthDateField);
    await tester.pumpAndSettle();

    await tester.tap(find.text('11').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih tanggal'));
    await tester.pumpAndSettle();

    expect(find.text('11-01-${DateTime.now().year - 18}'), findsOneWidget);
  });

  testWidgets('guardian account form scrolls with the keyboard open', (
    tester,
  ) async {
    await _pumpWithKeyboard(tester, const GuardianAccountScreen());

    await tester.ensureVisible(find.text('Kirim lewat WhatsApp'));
    expect(find.text('Kirim lewat WhatsApp').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoginScreen submits from tablet keyboard done action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AppThemeController.instance.updateDarkMode(false);

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();

    expect(fields, hasLength(2));
    expect(fields.first.textInputAction, TextInputAction.next);
    expect(fields.last.textInputAction, TextInputAction.done);
    expect(fields.last.onSubmitted, isNotNull);
  });

  testWidgets('ForgotPasswordScreen scrolls when keyboard is visible', (
    tester,
  ) async {
    await _pumpWithKeyboard(tester, const ForgotPasswordScreen());

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('OtpVerificationScreen confirms from keyboard done action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AppThemeController.instance.updateDarkMode(false);

    await tester.pumpWidget(
      const MaterialApp(home: OtpVerificationScreen(idOtp: 'otp-id')),
    );

    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();

    expect(fields, hasLength(6));
    expect(fields.last.textInputAction, TextInputAction.done);
    expect(fields.last.onSubmitted, isNotNull);
  });
}

Future<void> _pumpWithKeyboard(WidgetTester tester, Widget child) async {
  SharedPreferences.setMockInitialValues({});
  await AppThemeController.instance.updateDarkMode(false);

  tester.view.physicalSize = const Size(390, 640);
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = const FakeViewPadding(bottom: 320);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);

  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump();
}
