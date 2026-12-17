import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

/// Thin wrapper around the Flask JSON API (/api/*). Holds the JWT token and
/// server base URL, and does the request/response/error plumbing so screens
/// only deal with plain Dart maps/lists.
class ApiService {
  static const _tokenKey = 'auth_token';
  static const _baseUrlKey = 'api_base_url';

  String? _token;
  String? _baseUrl;

  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  Future<String> getBaseUrl() async {
    if (_baseUrl != null) return _baseUrl!;
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_baseUrlKey) ?? defaultApiBaseUrl;
    return _baseUrl!;
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url);
  }

  Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    return _token;
  }

  Future<void> _setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  dynamic _decode(http.Response resp) {
    Map<String, dynamic> body = {};
    List<dynamic>? listBody;
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is List) {
        listBody = decoded;
      } else if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {
      // non-JSON body (e.g. connection dropped mid-response)
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return listBody ?? body;
    }

    final message = body['error'] as String? ?? 'Request failed (${resp.statusCode})';
    throw ApiException(message, resp.statusCode);
  }

  Future<Uri> _uri(String path) async {
    final base = await getBaseUrl();
    return Uri.parse('$base$path');
  }

  Future<dynamic> get(String path) async {
    final resp = await http
        .get(await _uri(path), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(resp);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final resp = await http
        .post(await _uri(path), headers: await _headers(auth: auth), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 15));
    return _decode(resp);
  }

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    final resp = await http
        .put(await _uri(path), headers: await _headers(), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 15));
    return _decode(resp);
  }

  Future<dynamic> delete(String path) async {
    final resp = await http
        .delete(await _uri(path), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(resp);
  }

  // ---------------- Auth ----------------

  Future<Map<String, dynamic>> login(String username, String password) async {
    final result = await post(
      '/api/login',
      body: {'username': username, 'password': password},
      auth: false,
    );
    await _setToken(result['token']);
    return Map<String, dynamic>.from(result['user']);
  }

  Future<void> logout() => clearToken();

  // ---------------- Employee ----------------

  Future<Map<String, dynamic>> employeeDashboard() async {
    final result = await get('/api/employee_dashboard');
    return Map<String, dynamic>.from(result);
  }

  Future<void> addExpense({
    required String destination,
    required String purpose,
    required String dateFrom,
    required String dateTo,
    required String currency,
    required double amount,
  }) {
    return post('/api/expenses', body: {
      'destination': destination,
      'purpose': purpose,
      'date_from': dateFrom,
      'date_to': dateTo,
      'currency': currency,
      'amount': amount,
    });
  }

  // ---------------- Flights ----------------

  /// Returns {'flights': [...], 'booking_counts': {...}} - booking_counts is
  /// only populated when the caller is a manager.
  Future<Map<String, dynamic>> getFlights() async {
    final result = await get('/api/flights');
    return Map<String, dynamic>.from(result);
  }

  Future<void> bookFlight({
    required String flightId,
    required String clientName,
    required String purpose,
    required String currency,
    required double amount,
  }) {
    return post('/api/flights/$flightId/book', body: {
      'client_name': clientName,
      'purpose': purpose,
      'currency': currency,
      'amount': amount,
    });
  }

  // ---------------- Manager ----------------

  Future<Map<String, dynamic>> managerDashboard() async {
    final result = await get('/api/dashboard');
    return Map<String, dynamic>.from(result);
  }

  Future<List<dynamic>> listEmployees() async {
    final result = await get('/api/employees');
    return List<dynamic>.from(result);
  }

  Future<void> addEmployee({
    required String username,
    required String email,
    required String password,
    required String role,
  }) {
    return post('/api/employees', body: {
      'username': username,
      'email': email,
      'password': password,
      'role': role,
    });
  }

  Future<void> editEmployee({
    required String employeeId,
    required String username,
    required String email,
    required String role,
    String? password,
  }) {
    final body = {'username': username, 'email': email, 'role': role};
    if (password != null && password.isNotEmpty) body['password'] = password;
    return put('/api/employees/$employeeId', body: body);
  }

  Future<void> deleteEmployee(String employeeId) => delete('/api/employees/$employeeId');

  // ---------------- Reports ----------------

  Future<List<dynamic>> listReports() async {
    final result = await get('/api/reports');
    return List<dynamic>.from(result);
  }

  Future<void> approveReport(String reportId) => post('/api/reports/$reportId/approve');

  Future<void> declineReport(String reportId, String comment) =>
      post('/api/reports/$reportId/decline', body: {'comment': comment});

  // ---------------- Notifications ----------------

  Future<Map<String, dynamic>> getNotifications() async {
    final result = await get('/api/notifications');
    return Map<String, dynamic>.from(result);
  }

  Future<void> markNotificationsRead() => post('/api/notifications/read_all');

  // ---------------- Currency ----------------

  Future<Map<String, dynamic>> exchangeRates() async {
    final result = await get('/api/exchange_rates');
    return Map<String, dynamic>.from(result);
  }

  Future<Map<String, dynamic>> convertCurrency({
    required double amount,
    required String from,
    required String to,
  }) async {
    final result = await post('/api/convert_currency', body: {
      'amount': amount,
      'from_currency': from,
      'to_currency': to,
    });
    return Map<String, dynamic>.from(result);
  }
}
