import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/models/models.dart';

/// Production Love Slip API (nginx prefix `/love-slip/`).
class ApiClient {
  ApiClient({
    this.baseUrl = 'http://89.117.3.182/love-slip',
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<Map<String, dynamic>> _decode(http.Response res) {
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw StateError('响应格式错误');
    }
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw StateError((body['error'] as String?) ?? '请求失败 (${res.statusCode})');
    }
    final data = body['data'];
    if (data is Map<String, dynamic>) return Future.value(data);
    if (data == null) return Future.value(<String, dynamic>{});
    throw StateError('响应 data 无效');
  }

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<({String token, AppUser user})> signInGuest(String nickname) async {
    final res = await _http.post(
      _uri('/api/v1/auth/guest'),
      headers: _headers(null),
      body: jsonEncode({'nickname': nickname}),
    );
    final data = await _decode(res);
    return (
      token: data['token'] as String,
      user: AppUser.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<({AppUser user, CoupleSpace? space, AppUser? partner})> me(
    String token,
  ) async {
    final res = await _http.get(_uri('/api/v1/me'), headers: _headers(token));
    final data = await _decode(res);
    return (
      user: AppUser.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
      space: data['space'] == null
          ? null
          : CoupleSpace.fromJson(Map<String, dynamic>.from(data['space'] as Map)),
      partner: data['partner'] == null
          ? null
          : AppUser.fromJson(Map<String, dynamic>.from(data['partner'] as Map)),
    );
  }

  Future<AppUser> updateMood(String token, Mood mood) async {
    final res = await _http.patch(
      _uri('/api/v1/me/mood'),
      headers: _headers(token),
      body: jsonEncode({'mood': mood.name}),
    );
    final data = await _decode(res);
    return AppUser.fromJson(data);
  }

  Future<CoupleSpace> createSpace(String token) async {
    final res = await _http.post(
      _uri('/api/v1/spaces'),
      headers: _headers(token),
      body: '{}',
    );
    final data = await _decode(res);
    return CoupleSpace.fromJson(data);
  }

  Future<CoupleSpace> joinSpace(String token, String inviteCode) async {
    final res = await _http.post(
      _uri('/api/v1/spaces/join'),
      headers: _headers(token),
      body: jsonEncode({'inviteCode': inviteCode}),
    );
    final data = await _decode(res);
    return CoupleSpace.fromJson(data);
  }

  Future<void> unpair(String token) async {
    final res = await _http.delete(
      _uri('/api/v1/spaces/me'),
      headers: _headers(token),
    );
    await _decode(res);
  }

  Future<({String token, AppUser user})> demoPartner(
    String token, {
    String nickname = '小熊',
  }) async {
    final res = await _http.post(
      _uri('/api/v1/spaces/demo-partner'),
      headers: _headers(token),
      body: jsonEncode({'nickname': nickname}),
    );
    final data = await _decode(res);
    return (
      token: data['token'] as String,
      user: AppUser.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<List<Letter>> listLetters(String token) async {
    final res = await _http.get(
      _uri('/api/v1/letters'),
      headers: _headers(token),
    );
    final data = await _decode(res);
    final items = (data['items'] as List? ?? const []);
    return items
        .map((e) => Letter.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Letter> sendLetter(String token, String body) async {
    final res = await _http.post(
      _uri('/api/v1/letters'),
      headers: _headers(token),
      body: jsonEncode({'body': body}),
    );
    final data = await _decode(res);
    return Letter.fromJson(data);
  }

  Future<void> markLetterRead(String token, String letterId) async {
    final res = await _http.post(
      _uri('/api/v1/letters/$letterId/read'),
      headers: _headers(token),
      body: '{}',
    );
    await _decode(res);
  }
}
