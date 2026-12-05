import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trip.dart';
import '../models/scan_result.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? detail;

  ApiException({
    required this.statusCode,
    required this.message,
    this.detail,
  });

  @override
  String toString() => 'ApiException: $statusCode - $message${detail != null ? ' ($detail)' : ''}';
}

class ApiClient {
  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? apiBaseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  String _extractError(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      if (json is Map && json.containsKey('detail')) {
        final detail = json['detail'];
        if (detail is String) return detail;
        if (detail is List) return detail.map((e) => e.toString()).join(', ');
      }
    } catch (_) {}
    return 'HTTP ${response.statusCode}: ${response.reasonPhrase}';
  }

  Future<List<Trip>> getTrips({String? date}) async {
    final uri = (date == null || date.isEmpty)
        ? _uri('/trips')
        : _uri('/trips').replace(queryParameters: {'date': date});
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as List;
      return data.map((e) => Trip.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'GET /trips failed',
      detail: _extractError(response),
    );
  }

  Future<ScanOut> scanReference({
    required String reference,
    String? staffTripId,
  }) async {
    final uri = _uri('/staff/scan').replace(queryParameters: {
      'reference': reference,
      if (staffTripId != null && staffTripId.isNotEmpty)
        'staff_trip_id': staffTripId,
    });
    final response = await _client
        .post(uri, headers: _headers)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return ScanOut.fromJson(data);
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'POST /staff/scan failed',
      detail: _extractError(response),
    );
  }

  Future<ConfirmBoardingOut> confirmBoarding({
    required String reference,
    String? staffTripId,
  }) async {
    final uri = _uri('/staff/confirm-boarding').replace(queryParameters: {
      'reference': reference,
      if (staffTripId != null && staffTripId.isNotEmpty)
        'staff_trip_id': staffTripId,
    });
    final response = await _client
        .post(uri, headers: _headers)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return ConfirmBoardingOut.fromJson(data);
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'POST /staff/confirm-boarding failed',
      detail: _extractError(response),
    );
  }

  Future<void> healthCheck() async {
    await _get('/health');
  }

  Future<void> _get(String path) async {
    final response = await _client
        .get(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ApiException(
      statusCode: response.statusCode,
      message: 'GET $path failed',
      detail: _extractError(response),
    );
  }

  void dispose() => _client.close();
}
