import 'dart:async';
import 'dart:convert';

import 'package:chatbot/models/invoice_models.dart';
import 'package:http/http.dart' as http;

class NoDokuInvoiceException implements Exception {
  final String message;

  const NoDokuInvoiceException([this.message = 'Tidak ada tagihan']);

  @override
  String toString() => message;
}

class InvoiceDashboardData {
  final InvoiceResponseData invoices;
  final List<PaymentHistoryEntry> paymentHistory;
  final OpenInvoiceAction? openInvoiceAction;
  final bool invoicesFailed;
  final bool paymentHistoryFailed;

  const InvoiceDashboardData({
    required this.invoices,
    required this.paymentHistory,
    required this.openInvoiceAction,
    this.invoicesFailed = false,
    this.paymentHistoryFailed = false,
  });
}

class InvoiceService {
  static const String _baseUrl = 'https://sismob.trisakti.ac.id/api';

  static Future<InvoiceDashboardData> fetchDashboard({
    required String idLogin,
    required String token,
    bool readOnly = false,
    http.Client? client,
  }) async {
    final credentials = {'IdLogin': idLogin, 'token': token};
    final (invoices, paymentHistory, openInvoiceAction) = await (
      _fetchDashboardPart(
        '/get-invoice',
        credentials,
        InvoiceResponseData.fromJson,
        client,
      ),
      _fetchDashboardPart(
        '/get-payment',
        credentials,
        _parsePaymentHistory,
        client,
      ),
      readOnly
          ? Future<OpenInvoiceAction?>.value()
          : _fetchDashboardPart(
              '/is-any-open-invoice',
              credentials,
              _parseOpenInvoice,
              client,
            ),
    ).wait;

    return InvoiceDashboardData(
      invoices:
          invoices ??
          const InvoiceResponseData(
            singleInvoice: null,
            detailInvoices: [],
            camabaInvoices: [],
          ),
      paymentHistory: paymentHistory ?? const [],
      openInvoiceAction: openInvoiceAction,
      invoicesFailed: invoices == null,
      paymentHistoryFailed: paymentHistory == null,
    );
  }

  static Future<T?> _fetchDashboardPart<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic>) parse,
    http.Client? client,
  ) async {
    try {
      final json = await _post(
        path,
        body: body,
        client: client,
        dashboard: true,
      );
      final status = int.tryParse(json['status'].toString());
      return status != null && status >= 400 ? null : parse(json);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> recalculateInvoice({
    required String idLogin,
    required String token,
    required List<String> invoiceIds,
  }) async {
    final response = await _post(
      '/recalculate-invoice',
      body: {'IdLogin': idLogin, 'token': token, 'idset': invoiceIds.join(',')},
    );

    return response['status'] == 200 && response['body'] != null;
  }

  static Future<GeneratedInvoiceBundle?> generateInvoice({
    required String idLogin,
    required String token,
    required String idSemester,
    required String idActivity,
  }) async {
    final response = await _post(
      '/generate-invoice',
      body: {
        'IdLogin': idLogin,
        'token': token,
        'IdSemester': idSemester,
        'idactivity': idActivity,
        'cuti': '',
      },
    );

    final result = GeneratedInvoiceResult.fromJson(
      Map<String, dynamic>.from(response['body'] ?? const {}),
    );
    return result.firstBundle;
  }

  static Future<ApproveInvoiceResponse> approveInvoice({
    required ApproveInvoiceRequest request,
  }) async {
    final response = await _post('/approve-invoice', body: request.toJson());

    return ApproveInvoiceResponse.fromJson(response);
  }

  static Future<String> getDokuPaymentUrl({
    required String idLogin,
    required String token,
  }) async {
    final response = await _post(
      '/doku-get-payment-url',
      body: {'IdLogin': idLogin, 'token': token},
    );

    final responseStatus = response['status']?.toString();
    final responseMessage =
        response['data']?.toString() ??
        response['body']?['data']?.toString() ??
        '';
    if (responseStatus == '400' &&
        responseMessage.toLowerCase().contains('tidak ada tagihan')) {
      throw NoDokuInvoiceException(responseMessage);
    }

    final url = _parseDokuPaymentUrl(response);
    if (url.isEmpty) {
      throw const FormatException('URL pembayaran DOKU tidak ditemukan.');
    }
    return url;
  }

  static Future<Map<String, dynamic>> _post(
    String path, {
    required Map<String, dynamic> body,
    http.Client? client,
    bool dashboard = false,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = {'Content-Type': 'application/json'};
    final encoded = jsonEncode(body);
    final request = client == null
        ? http.post(uri, headers: headers, body: encoded)
        : client.post(uri, headers: headers, body: encoded);
    final response = await (dashboard
        ? request.timeout(const Duration(seconds: 20))
        : request);
    if (dashboard &&
        (response.statusCode < 200 || response.statusCode >= 300)) {
      throw const FormatException('Respons data keuangan gagal.');
    }

    final parsedBody = _extractJsonObject(response.body);
    return json.decode(parsedBody) as Map<String, dynamic>;
  }

  static String _extractJsonObject(String responseBody) {
    final startIndex = responseBody.indexOf('{');
    final endIndex = responseBody.lastIndexOf('}');
    if (startIndex == -1 || endIndex == -1 || endIndex < startIndex) {
      return responseBody;
    }
    return responseBody.substring(startIndex, endIndex + 1);
  }

  static List<PaymentHistoryEntry> _parsePaymentHistory(
    Map<String, dynamic> json,
  ) {
    return ((json['body']?['data'] as List?) ?? [])
        .whereType<Map>()
        .map(
          (item) =>
              PaymentHistoryEntry.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  static OpenInvoiceAction? _parseOpenInvoice(Map<String, dynamic> json) {
    if (json['status'] == 200 && json['body'] != null) {
      return OpenInvoiceAction.fromJson(
        Map<String, dynamic>.from(json['body']),
      );
    }

    return null;
  }

  static String _parseDokuPaymentUrl(Map<String, dynamic> json) {
    final candidates = [
      json['payment']?['url'],
      json['body']?['payment']?['url'],
      json['body']?['data']?['payment']?['url'],
      json['body']?['data']?['response']?['payment']?['url'],
      json['body']?['data']?['url'],
      json['data']?['payment']?['url'],
      json['data']?['response']?['payment']?['url'],
      json['data']?['url'],
    ];

    for (final candidate in candidates) {
      final value = candidate?.toString().trim() ?? '';
      if (value.startsWith('http')) {
        return value;
      }
    }

    return _findHttpUrl(json);
  }

  static String _findHttpUrl(dynamic source) {
    if (source is Map) {
      for (final entry in source.entries) {
        if (entry.key.toString().toLowerCase() == 'url') {
          final value = entry.value?.toString().trim() ?? '';
          if (value.startsWith('http')) {
            return value;
          }
        }

        final nested = _findHttpUrl(entry.value);
        if (nested.isNotEmpty) {
          return nested;
        }
      }
    }

    if (source is List) {
      for (final item in source) {
        final nested = _findHttpUrl(item);
        if (nested.isNotEmpty) {
          return nested;
        }
      }
    }

    return '';
  }
}
