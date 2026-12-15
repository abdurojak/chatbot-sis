import 'dart:convert';

import 'package:chatbot/models/auth_models.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const String _baseUrl = 'https://sismob.trisakti.ac.id/api';

  static Future<LoginResult> login({
    required String user,
    required String password,
    bool guardian = false,
    http.Client? client,
  }) async {
    final response = await _post(
      '/login',
      body: {'user': user, 'password': password},
      client: client,
    );

    final result = LoginResult.fromJson(
      response.json,
      statusCode: response.statusCode,
    );

    final session = result.session;
    if (!result.isSuccess || session == null || session.role != null) {
      return result;
    }

    String? role;
    try {
      final lookupId = guardian ? session.userId.trim() : session.idLogin;
      if (lookupId.isNotEmpty) {
        role = await getRole(idLogin: lookupId, client: client);
      }
    } catch (_) {
      role = null;
    }
    return LoginResult(
      isSuccess: result.isSuccess,
      message: result.message,
      idOtp: result.idOtp,
      session: session.copyWith(role: role),
    );
  }

  static Future<String?> getRole({
    required String idLogin,
    http.Client? client,
  }) async {
    final response = await _post(
      '/get-role',
      body: {'IdLogin': idLogin},
      client: client,
    );

    return _readNullableString(response.json['role']);
  }

  static Future<OtpVerificationResult> verifyOtp({
    required String idOtp,
    required String otpCode,
    http.Client? client,
  }) async {
    final response = await _post(
      '/otp-verification',
      body: {'id_otp': idOtp, 'kode_otp': otpCode},
      client: client,
    );

    return OtpVerificationResult.fromJson(
      response.json,
      statusCode: response.statusCode,
    );
  }

  static Future<({bool sent, String? nim})> requestGuardianAccount({
    required String studentPhone,
    required DateTime studentBirthDate,
    required String motherName,
    required String guardianPhone,
    http.Client? client,
  }) async {
    final day = studentBirthDate.day.toString().padLeft(2, '0');
    final month = studentBirthDate.month.toString().padLeft(2, '0');
    final year = studentBirthDate.year.toString().padLeft(4, '0');
    final response = await _post(
      '/get-ot-account',
      body: {
        'std_hp': studentPhone,
        'std_dob': '$day-$month-$year',
        'nama_ibu': motherName,
        'no_hp_anda': guardianPhone,
      },
      client: client,
    );

    const rejected = (sent: false, nim: null);
    if (response.statusCode < 200 || response.statusCode >= 300)
      return rejected;
    final status = response.json['status']?.toString().trim().toLowerCase();
    final code = int.tryParse(status ?? '');
    if (response.json['success'] == false || (code != null && code >= 400)) {
      return rejected;
    }
    if (response.json['success'] == true ||
        status == 'success' ||
        (code != null && code >= 200 && code < 300)) {
      final body = response.json['body'];
      return (
        sent: true,
        nim: _readNullableString(body is Map ? body['nim'] : null),
      );
    }
    if (status == 'error' || status == 'failed' || status == 'fail')
      return rejected;
    throw const FormatException('Status pengiriman akun tidak dikenali.');
  }

  static Future<({AuthSession? session, String message})> verifyGuardianOtp({
    required String nim,
    required String otpCode,
    http.Client? client,
  }) async {
    final response = await _post(
      '/ot-otp-verification',
      body: {'nim': nim, 'kode_otp': otpCode},
      client: client,
    );
    final json = response.json;
    final rawBody = json['body'];
    final body = rawBody is Map<String, dynamic> ? rawBody : json;
    final rawData = body['data'];
    final data = rawData is Map<String, dynamic> ? rawData : body;
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        [json, body, data].any((part) {
          final status = part['status']?.toString().trim().toLowerCase();
          final code = int.tryParse(status ?? '');
          return part['success'] == false ||
              (code != null && code != 0 && (code < 200 || code >= 300)) ||
              const {'error', 'failed', 'fail', 'invalid'}.contains(status);
        })) {
      return (
        session: null,
        message: 'Kode OTP atau NIM tidak dapat diverifikasi.',
      );
    }

    final session = AuthSession.fromLoginJson({
      ...data,
      'IdLogin': data['IdLogin'] ?? data['IdOT'],
      'userid': data['userid'] ?? data['IdOT'],
      'parentname': data['parentname'] ?? data['ParentName'],
      'stdname': data['stdname'] ?? data['StudentName'],
      'nim': data['nim'] ?? nim,
      'role': data['role'] ?? 'OTW',
    });
    if (!session.isGuardian ||
        session.token.trim().isEmpty ||
        session.userId.trim().isEmpty) {
      return (
        session: null,
        message: 'Server SIS belum mengembalikan sesi wali yang lengkap.',
      );
    }
    return (session: session, message: 'Verifikasi berhasil.');
  }

  static Future<_JsonResponse> _post(
    String path, {
    required Map<String, dynamic> body,
    http.Client? client,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = {'Content-Type': 'application/json'};
    final encodedBody = jsonEncode(body);
    final request = client == null
        ? http.post(uri, headers: headers, body: encodedBody)
        : client.post(uri, headers: headers, body: encodedBody);
    final isAccountRequest =
        path == '/get-ot-account' || path == '/ot-otp-verification';
    final response = await (isAccountRequest
        ? request.timeout(const Duration(seconds: 25))
        : request);
    if (isAccountRequest &&
        (response.statusCode < 200 || response.statusCode >= 300)) {
      return _JsonResponse(statusCode: response.statusCode, json: const {});
    }

    return _JsonResponse(
      statusCode: response.statusCode,
      json: path == '/login' || isAccountRequest
          ? _decodeSisResponse(response.body)
          : jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  static Map<String, dynamic> _decodeSisResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // SIS may add server output around the JSON.
      final start = body.indexOf('{');
      final end = body.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          final decoded = jsonDecode(body.substring(start, end + 1));
          if (decoded is Map<String, dynamic>) return decoded;
        } on FormatException {
          // Report an invalid response without exposing the response body.
        }
      }
    }
    throw const FormatException('Respons SIS tidak valid.');
  }
}

class _JsonResponse {
  final int statusCode;
  final Map<String, dynamic> json;

  const _JsonResponse({required this.statusCode, required this.json});
}

String? _readNullableString(dynamic value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) {
    return null;
  }
  return text;
}
