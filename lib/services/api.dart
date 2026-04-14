import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Api {
  static String get baseUrl {
    final url = dotenv.env['VITE_API_BASE_URL'];
    if (url == null || url.isEmpty) {
      throw Exception('VITE_API_BASE_URL not set in .env file');
    }
    return '$url/api';
  }

  static final HttpClient _client = HttpClient()
    ..badCertificateCallback = (X509Certificate cert, String host, int port) {
      print('Certificate verification disabled for: $host:$port');
      return true;
    };

  static const String tokenKey = 'authToken';

  static Future<Map<String, String>> _getHeaders({String? token}) async {
    final headers = {
      'Content-Type': 'application/json',
    };

    String? authToken = token;
    if (authToken == null) {
      final prefs = await SharedPreferences.getInstance();
      authToken = prefs.getString(tokenKey);
    }

    if (authToken != null && authToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }

    return headers;
  }

  static Future<void> _handleError(int statusCode) async {
    switch (statusCode) {
      case 401:
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(tokenKey);
        print('Unauthorized: Token cleared');
        break;
      case 403:
        print('Forbidden: Access denied');
        break;
      default:
        print('Error: HTTP $statusCode');
    }
  }

  static Future<http.Response> post(
    String endpoint,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final headers = await _getHeaders(token: token);

      print('POST: $url');
      print('Body: $body');

      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw Exception('Request timeout'),
      );

      print('Response: ${response.statusCode}');

      if (response.statusCode >= 400) {
        await _handleError(response.statusCode);
      }

      return response;
    } on SocketException catch (e) {
      print('Socket Error: $e');
      throw Exception('Network Error: Cannot reach API at $baseUrl');
    } catch (e) {
      print('API Error: $e');
      throw Exception('API Error: $e');
    }
  }

  static Future<http.Response> get(
    String endpoint, {
    String? token,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final headers = await _getHeaders(token: token);

      print('GET: $url');

      final response = await http.get(
        url,
        headers: headers,
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw Exception('Request timeout'),
      );

      print('Response: ${response.statusCode}');

      if (response.statusCode >= 400) {
        await _handleError(response.statusCode);
      }

      return response;
    } on SocketException catch (e) {
      print('Socket Error: $e');
      throw Exception('Network Error: Cannot reach API at $baseUrl');
    } catch (e) {
      print('API Error: $e');
      throw Exception('API Error: $e');
    }
  }

  static Future<http.Response> put(
    String endpoint,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final headers = await _getHeaders(token: token);

      print('PUT: $url');

      final response = await http.put(
        url,
        headers: headers,
        body: jsonEncode(body),
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw Exception('Request timeout'),
      );

      if (response.statusCode >= 400) {
        await _handleError(response.statusCode);
      }

      return response;
    } catch (e) {
      print('API Error: $e');
      throw Exception('API Error: $e');
    }
  }

  static Future<http.Response> delete(
    String endpoint, {
    String? token,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final headers = await _getHeaders(token: token);

      print('DELETE: $url');

      final response = await http.delete(
        url,
        headers: headers,
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw Exception('Request timeout'),
      );

      if (response.statusCode >= 400) {
        await _handleError(response.statusCode);
      }

      return response;
    } catch (e) {
      print('API Error: $e');
      throw Exception('API Error: $e');
    }
  }

  static Future<void> saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(tokenKey, token);
    } catch (e) {
      print('Error saving token: $e');
    }
  }

  static Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(tokenKey);
    } catch (e) {
      return null;
    }
  }

  static Future<void> clearToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(tokenKey);
    } catch (e) {
      print('Error clearing token: $e');
    }
  }

  static Future<http.Response> multipartRequest(
    String method,
    String endpoint,
    File file, {
    String? token,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final headers = await _getHeaders(token: token);
      
      // Remove Content-Type for multipart, let http package set it
      headers.remove('Content-Type');

      print('$method (Multipart): $url');

      final request = http.MultipartRequest(method, url);
      request.headers.addAll(headers);
      request.files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 120),
        onTimeout: () => throw Exception('Request timeout'),
      );

      final response = await http.Response.fromStream(streamedResponse);

      print('Response: ${response.statusCode}');

      if (response.statusCode >= 400) {
        await _handleError(response.statusCode);
      }

      return response;
    } catch (e) {
      print('API Error: $e');
      throw Exception('API Error: $e');
    }
  }
}
