import 'dart:async';
import 'dart:convert';

import 'package:chatbot/component/authentication.dart';
import 'package:chatbot/models/auth_models.dart';
import 'package:chatbot/services/auth_service.dart';
import 'package:chatbot/services/session_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AuthService', () {
    test('guardian OTP sends NIM and reads the verified session', () async {
      final client = _RecordingClient([
        {
          'status': '000',
          'data': {
            'token': 'session-token',
            'IdOT': 'wali-test',
            'stdid': 'student-test',
            'ParentName': 'Nama Wali',
            'StudentName': 'Nama Mahasiswa',
          },
        },
        {
          'status': 200,
          'body': {'status': 400, 'token': 'ignore', 'userid': 'wali-test'},
        },
        {
          'status': 200,
          'body': {'message': 'OTP valid'},
        },
      ]);
      Future<({AuthSession? session, String message})> verify() =>
          AuthService.verifyGuardianOtp(
            nim: '064100000001',
            otpCode: '123456',
            client: client,
          );

      final result = await verify();
      expect(client.paths.first, '/api/ot-otp-verification');
      expect(client.requestBodies.first, {
        'nim': '064100000001',
        'kode_otp': '123456',
      });
      expect(result.session?.isGuardian, isTrue);
      expect(result.session?.nim, '064100000001');
      expect(result.session?.userId, 'wali-test');
      expect(result.session?.studentId, 'student-test');
      expect(result.session?.guardianName, 'Nama Wali');
      expect(result.session?.studentName, 'Nama Mahasiswa');
      expect((await verify()).session, isNull);
      expect((await verify()).session, isNull);

      SharedPreferences.setMockInitialValues({});
      await AuthStorage.saveVerifiedGuardianSession(result.session!);
      final stored = await SessionService.loadSession();
      expect(stored?.idLogin, 'student-test');
      expect(stored?.userId, 'wali-test');
      expect(await AuthStorage.getIdLogin(), 'student-test');
    });

    test(
      'guardian account request sends the four backend parameters',
      () async {
        final client = _RecordingClient([
          '<br>Notice\n{"status":200,"body":{"nim":"064100000001"}}',
          {'status': 400},
        ]);
        Future<({bool sent, String? nim})> request() =>
            AuthService.requestGuardianAccount(
              studentPhone: '081234567890',
              studentBirthDate: DateTime(2005, 4, 7),
              motherName: 'Nama Contoh',
              guardianPhone: '+6281200000000',
              client: client,
            );

        expect(await request(), (sent: true, nim: '064100000001'));
        expect(await request(), (sent: false, nim: null));
        expect(client.paths, ['/api/get-ot-account', '/api/get-ot-account']);
        expect(client.requestBodies.first, {
          'std_hp': '081234567890',
          'std_dob': '07-04-2005',
          'nama_ibu': 'Nama Contoh',
          'no_hp_anda': '+6281200000000',
        });
      },
    );

    test('guardian login looks up a missing role using userid', () async {
      final client = _RecordingClient([
        {
          'token': 'login-token',
          'IdLogin': 'legacy-id',
          'userid': 'guardian-user',
          'parentname': 'Nama Wali',
          'id_otp': 'otp-id',
        },
        {'role': 'OTW'},
      ]);

      final result = await AuthService.login(
        user: 'guardian',
        password: 'secret',
        guardian: true,
        client: client,
      );

      expect(result.session?.isGuardian, isTrue);
      expect(result.session?.guardianName, 'Nama Wali');
      expect(client.requestBodies[1], {'IdLogin': 'guardian-user'});
    });

    test(
      'existing verified guardian session exposes userid to API callers',
      () async {
        SharedPreferences.setMockInitialValues({
          'flutter.token': 'existing-token',
          'flutter.idLogin': 'legacy-id',
          'flutter.userid': 'guardian-user',
          'flutter.nim': '',
          'flutter.role': 'OTW',
          'flutter.verified_guardian': true,
        });

        expect((await SessionService.loadSession())?.idLogin, 'guardian-user');
        expect(
          (await AuthStorage.loadVerifiedGuardianSession())?.idLogin,
          'guardian-user',
        );
        expect(await AuthStorage.getIdLogin(), 'guardian-user');
      },
    );

    test('login accepts guardian JSON surrounded by server output', () async {
      final payload = jsonEncode({
        'token': 'login-token',
        'IdLogin': 'guardian-id',
        'id_otp': 'otp-id',
        'role': 'OTW',
      });
      final client = _RecordingClient(['<br>Server notice\n$payload\n<br>']);

      final result = await AuthService.login(
        user: 'guardian',
        password: 'secret',
        client: client,
      );

      expect(result.isSuccess, isTrue);
      expect(result.session?.isGuardian, isTrue);
      expect(result.idOtp, 'otp-id');
      expect(client.paths, ['/api/login']);
    });

    test('getRole posts IdLogin and parses role', () async {
      final client = _RecordingClient([
        {'role': 'STD'},
      ]);

      final role = await AuthService.getRole(idLogin: '214908', client: client);

      expect(role, 'STD');
      expect(client.paths, ['/api/get-role']);
      expect(client.requestBodies.single, {'IdLogin': '214908'});
    });

    test(
      'login fetches role when login response does not include it',
      () async {
        final client = _RecordingClient([
          {
            'token': 'login-token',
            'IdLogin': '214908',
            'userid': '214908',
            'nim': '214908',
            'stdname': 'AHMAD  ARDIANSYAH',
            'id_otp': 'otp-id',
            'Active': '1',
          },
          {'role': 'STD'},
        ]);

        final result = await AuthService.login(
          user: '214908',
          password: 'secret',
          client: client,
        );

        expect(result.isSuccess, isTrue);
        expect(result.session?.studentName, 'AHMAD  ARDIANSYAH');
        expect(result.session?.role, 'STD');
        expect(client.paths, ['/api/login', '/api/get-role']);
        expect(client.requestBodies[1], {'IdLogin': '214908'});
      },
    );

    test('login stays successful when fallback role lookup fails', () async {
      final client = _RecordingClient([
        {
          'token': 'login-token',
          'IdLogin': '214908',
          'userid': '214908',
          'nim': '214908',
          'id_otp': 'otp-id',
          'Active': '1',
        },
        'not json',
      ]);

      final result = await AuthService.login(
        user: '214908',
        password: 'secret',
        client: client,
      );

      expect(result.isSuccess, isTrue);
      expect(result.session?.role, isNull);
      expect(client.paths, ['/api/login', '/api/get-role']);
    });

    test('AuthStorage stores and loads student name', () async {
      SharedPreferences.setMockInitialValues({});

      await AuthStorage.saveSession(
        const AuthSession(
          token: 'token',
          idLogin: '241150',
          userId: 'U-241150',
          nim: '064102400002',
          studentName: 'AHMAD  ARDIANSYAH',
        ),
      );

      final prefs = await SharedPreferences.getInstance();
      final session = await AuthStorage.loadSession();

      expect(prefs.getString('stdname'), 'AHMAD  ARDIANSYAH');
      expect(session?.studentName, 'AHMAD  ARDIANSYAH');
    });
  });
}

class _RecordingClient extends http.BaseClient {
  final List<Object> _responses;
  final paths = <String>[];
  final requestBodies = <Map<String, dynamic>>[];

  _RecordingClient(this._responses);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    paths.add(request.url.path);

    if (request is http.Request) {
      requestBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
    }

    final response = _responses.removeAt(0);
    final body = response is String ? response : jsonEncode(response);
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}
