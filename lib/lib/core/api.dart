// api.dart — talks to the Node.js server.
// Every call sends "Authorization: Bearer <token>". A wrong/expired token (401) sends the user back to login.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';
import 'util.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class Api {
  static String? token;
  static Map<String, dynamic> user = {};
  static String base = '';
  static void Function()? onUnauthorized;

  // The server address comes from lib/core/api_config.dart  (ApiConfig.serverUrl).
  // On a phone/desktop app, an address typed on the login screen ("Server address") is saved and wins.
  // In Chrome (web) the address ALWAYS comes from api_config.dart.

  static String get role => str(user['role']);
  static String get name => str(user['name']);
  static bool get baseIsPlaceholder => false;

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    if (kIsWeb) await p.remove('apiBase'); // forget any old address saved in the browser
    final saved = kIsWeb ? '' : (p.getString('apiBase') ?? '');
    base = saved.isNotEmpty ? saved : ApiConfig.baseUrl;
    final u = p.getString('user');
    if (u != null) {
      try {
        user = asMap(jsonDecode(u));
      } catch (_) {}
    }
    if (user.isEmpty) token = null;
    debugPrint('KIMS API base = $base'); // look for this line in the Debug Console
  }

  // "https://my-hospital.vercel.app" -> "https://my-hospital.vercel.app/api"
  static Future<void> setBase(String v) async {
    if (kIsWeb) {
      base = ApiConfig.baseUrl; // web: never use a typed/saved address
      return;
    }
    var s = v.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    final p = await SharedPreferences.getInstance();
    if (s.isEmpty || s == ApiConfig.baseUrl.replaceAll(RegExp(r'/api$'), '')) {
      // nothing typed: use the address from api_config.dart
      await p.remove('apiBase');
      base = ApiConfig.baseUrl;
      return;
    }
    if (!s.startsWith('http')) s = 'https://$s';
    if (!s.endsWith('/api')) s = '$s/api';
    base = s;
    await p.setString('apiBase', s);
  }

  static Future<void> login(String username, String password) async {
    final r = asMap(await post(Endpoints.login, {'username': username, 'password': password}));
    token = str(r['token']);
    user = asMap(r['user']);
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await p.setString('user', jsonEncode(user));
  }

  static Future<void> logout() async {
    token = null;
    user = {};
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
  }

  // address of the website itself, e.g. https://my-hospital.vercel.app (used for Excel download links)
  static String get origin => Uri.parse(base).origin;

  static Future<dynamic> _send(String method, String path, Object? body, Map<String, String>? query) async {
    var uri = Uri.parse('$base$path');
    if (query != null && query.isNotEmpty) uri = uri.replace(queryParameters: query);
    debugPrint('KIMS API $method $uri');
    final headers = <String, String>{'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    http.Response r;
    try {
      final enc = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'POST':
          r = await http.post(uri, headers: headers, body: enc ?? '{}');
          break;
        case 'PUT':
          r = await http.put(uri, headers: headers, body: enc ?? '{}');
          break;
        case 'PATCH':
          r = await http.patch(uri, headers: headers, body: enc ?? '{}');
          break;
        case 'DELETE':
          r = await http.delete(uri, headers: headers);
          break;
        default:
          r = await http.get(uri, headers: headers);
      }
    } catch (_) {
      throw ApiException('Cannot reach the server. Check the internet and the server address.');
    }
    dynamic data;
    try {
      data = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {}
    if (r.statusCode == 401 && path != Endpoints.login) {
      onUnauthorized?.call();
      throw ApiException('Please login again', 401);
    }
    if (r.statusCode >= 400) {
      final msg = data is Map && data['error'] != null ? data['error'].toString() : 'Something went wrong (${r.statusCode})';
      throw ApiException(msg, r.statusCode);
    }
    return data;
  }

  static Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, null, query);
  static Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body, null);
  static Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body, null);
  static Future<dynamic> patch(String path, [Object? body]) => _send('PATCH', path, body, null);
  static Future<dynamic> delete(String path) => _send('DELETE', path, null, null);

  static Future<List<Map<String, dynamic>>> getList(String path, {Map<String, String>? query}) async => asList(await get(path, query: query));
  static Future<Map<String, dynamic>> getMap(String path, {Map<String, String>? query}) async => asMap(await get(path, query: query));
}