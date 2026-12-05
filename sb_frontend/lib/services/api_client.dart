import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trip.dart';
import '../models/booking.dart';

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

  Future<T> _get<T>(String path, T Function(Map<String, dynamic>) fromJson) async {
    final response = await _client
        .get(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      if (data is List) {
        // Handle list responses
        return fromJson({'items': data} as Map<String, dynamic>);
      }
      return fromJson(data as Map<String, dynamic>);
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'GET $path failed',
      detail: _extractError(response),
    );
  }

  Future<T> _post<T>(String path, Map<String, dynamic> body, T Function(Map<String, dynamic>) fromJson, {Map<String, String>? query}) async {
    final uri = query == null ? _uri(path) : _uri(path).replace(queryParameters: query);
    final response = await _client
        .post(uri, headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      return fromJson(data as Map<String, dynamic>);
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'POST $path failed',
      detail: _extractError(response),
    );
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

  Future<BookingResponse> createBooking({
    required String tripId,
    required String studentName,
    required String studentId,
  }) =>
      _post('/bookings', {
        'trip_id': tripId,
        'student_name': studentName,
        'student_id': studentId,
      }, BookingResponse.fromJson);

  Future<BookingResponse> getBooking(String reference) =>
      _get('/bookings/$reference', BookingResponse.fromJson);

  /// Look up bookings by student ID (case-insensitive, whitespace-tolerant)
  /// and/or booking reference. Returns a list (possibly empty).
  Future<List<BookingResponse>> lookupBookings({
    String? studentId,
    String? reference,
    String? status,
  }) async {
    final query = <String, String>{
      if (studentId != null && studentId.isNotEmpty)
        'student_id': studentId,
      if (reference != null && reference.isNotEmpty) 'reference': reference,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    if (query.isEmpty) {
      return [];
    }
    final uri = _uri('/bookings/lookup').replace(queryParameters: query);
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as List;
      return data
          .map((e) => BookingResponse.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'GET /bookings/lookup failed',
      detail: _extractError(response),
    );
  }

  Future<BookingResponse> cancelBooking(String reference) =>
      _post('/bookings/$reference/cancel', {}, BookingResponse.fromJson);

  void dispose() => _client.close();
}