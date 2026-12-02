import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/models.dart';
import 'api_client.dart';

/// Users / pairing / letters → production API; token cached on-device.
class CoupleRepository {
  CoupleRepository(this._prefs, {ApiClient? api}) : _api = api ?? ApiClient();

  final SharedPreferences _prefs;
  final ApiClient _api;

  static const _kToken = 'authToken';
  static const _kPartnerToken = 'partnerAuthToken';
  static const _kUserCache = 'userCache';
  static const _kSpaceCache = 'spaceCache';
  static const _kPartnerCache = 'partnerCache';
  static const _kLetters = 'letters';
  static const _kPushEnabled = 'pushEnabled';

  String? get token => _prefs.getString(_kToken);

  AppUser? get currentUser {
    final raw = _prefs.getString(_kUserCache);
    if (raw == null || raw.isEmpty) return null;
    return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  String? get currentUserId => currentUser?.id;

  CoupleSpace? get cachedSpace {
    final raw = _prefs.getString(_kSpaceCache);
    if (raw == null || raw.isEmpty) return null;
    return CoupleSpace.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  AppUser? get cachedPartner {
    final raw = _prefs.getString(_kPartnerCache);
    if (raw == null || raw.isEmpty) return null;
    return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> _saveSession({
    required String token,
    required AppUser user,
    CoupleSpace? space,
    AppUser? partner,
  }) async {
    await _prefs.setString(_kToken, token);
    await _prefs.setString(_kUserCache, jsonEncode(user.toJson()));
    if (space != null) {
      await _prefs.setString(_kSpaceCache, jsonEncode(space.toJson()));
    } else {
      await _prefs.remove(_kSpaceCache);
    }
    if (partner != null) {
      await _prefs.setString(_kPartnerCache, jsonEncode(partner.toJson()));
    } else {
      await _prefs.remove(_kPartnerCache);
    }
  }

  Future<AppUser?> bootstrap() async {
    final t = token;
    if (t == null || t.isEmpty) return null;
    try {
      final view = await _api.me(t);
      await _saveSession(
        token: t,
        user: view.user,
        space: view.space,
        partner: view.partner,
      );
      return view.user;
    } catch (_) {
      return currentUser;
    }
  }

  Future<AppUser> signInGuest(String nickname) async {
    final sess = await _api.signInGuest(nickname);
    await _prefs.remove(_kPartnerToken);
    await _saveSession(token: sess.token, user: sess.user);
    return sess.user;
  }

  Future<void> signOut() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kPartnerToken);
    await _prefs.remove(_kUserCache);
    await _prefs.remove(_kSpaceCache);
    await _prefs.remove(_kPartnerCache);
  }

  Future<AppUser> updateUser(AppUser user) async {
    final t = token;
    if (t == null) throw StateError('未登录');
    if (user.mood != currentUser?.mood) {
      final updated = await _api.updateMood(t, user.mood);
      final view = await _api.me(t);
      await _saveSession(
        token: t,
        user: updated,
        space: view.space,
        partner: view.partner,
      );
      return updated;
    }
    return user;
  }

  CoupleSpace? getSpace(String id) {
    final s = cachedSpace;
    if (s?.id == id) return s;
    return null;
  }

  CoupleSpace? spaceForUser(String userId) {
    if (currentUser?.id != userId) return null;
    return cachedSpace;
  }

  Future<CoupleSpace> createSpace(String userId) async {
    final t = token;
    if (t == null || currentUser?.id != userId) throw StateError('未登录');
    final space = await _api.createSpace(t);
    final view = await _api.me(t);
    await _saveSession(
      token: t,
      user: view.user,
      space: view.space ?? space,
      partner: view.partner,
    );
    return space;
  }

  Future<CoupleSpace> joinSpace(String userId, String inviteCode) async {
    final t = token;
    if (t == null || currentUser?.id != userId) throw StateError('未登录');
    final space = await _api.joinSpace(t, inviteCode);
    final view = await _api.me(t);
    await _saveSession(
      token: t,
      user: view.user,
      space: view.space ?? space,
      partner: view.partner,
    );
    return space;
  }

  Future<AppUser> createDemoPartner(String myUserId, String partnerNickname) async {
    final t = token;
    if (t == null || currentUser?.id != myUserId) throw StateError('未登录');
    final sess = await _api.demoPartner(t, nickname: partnerNickname);
    await _prefs.setString(_kPartnerToken, sess.token);
    final view = await _api.me(t);
    await _saveSession(
      token: t,
      user: view.user,
      space: view.space,
      partner: view.partner ?? sess.user,
    );
    return sess.user;
  }

  Future<void> unpair(String userId) async {
    final t = token;
    if (t == null || currentUser?.id != userId) return;
    await _api.unpair(t);
    await _prefs.remove(_kPartnerToken);
    final view = await _api.me(t);
    await _saveSession(
      token: t,
      user: view.user,
      space: view.space,
      partner: view.partner,
    );
  }

  AppUser? partnerOf(String userId) {
    if (currentUser?.id != userId) return null;
    return cachedPartner;
  }

  AppUser? getUser(String id) {
    final me = currentUser;
    if (me?.id == id) return me;
    final partner = cachedPartner;
    if (partner?.id == id) return partner;
    return null;
  }

  List<Letter> _readLettersCache() {
    final raw = _prefs.getString(_kLetters);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Letter.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeLettersCache(List<Letter> letters) async {
    await _prefs.setString(
      _kLetters,
      jsonEncode(letters.map((l) => l.toJson()).toList()),
    );
  }

  List<Letter> lettersForSpace(String spaceId) {
    final list = _readLettersCache().where((l) => l.spaceId == spaceId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<Letter>> refreshLetters() async {
    final t = token;
    if (t == null) return [];
    final list = await _api.listLetters(t);
    await _writeLettersCache(list);
    return list;
  }

  Future<Letter> sendLetter({
    required String spaceId,
    required String fromUserId,
    required String body,
  }) async {
    final t = token;
    if (t == null) throw StateError('未登录');
    final letter = await _api.sendLetter(t, body);
    final cached = _readLettersCache()
      ..removeWhere((l) => l.id == letter.id)
      ..insert(0, letter);
    await _writeLettersCache(cached);
    return letter;
  }

  Future<void> markLetterRead(String letterId) async {
    final t = token;
    if (t == null) return;
    await _api.markLetterRead(t, letterId);
    final letters = _readLettersCache();
    final i = letters.indexWhere((l) => l.id == letterId);
    if (i < 0) return;
    letters[i] = letters[i].copyWith(read: true);
    await _writeLettersCache(letters);
  }

  bool get pushEnabled => _prefs.getBool(_kPushEnabled) ?? true;

  Future<void> setPushEnabled(bool value) =>
      _prefs.setBool(_kPushEnabled, value);

  /// Same-device demo: swap to partner session token from demo-partner.
  Future<void> switchToUser(String userId) async {
    final partner = cachedPartner;
    final partnerToken = _prefs.getString(_kPartnerToken);
    final meToken = token;
    if (partner == null || partner.id != userId || partnerToken == null) {
      throw StateError('还没有可切换的另一半账号');
    }
    if (meToken == null) throw StateError('未登录');

    // Remember my token so we can switch back later.
    await _prefs.setString(_kPartnerToken, meToken);
    final view = await _api.me(partnerToken);
    await _saveSession(
      token: partnerToken,
      user: view.user,
      space: view.space,
      partner: view.partner,
    );
  }
}
