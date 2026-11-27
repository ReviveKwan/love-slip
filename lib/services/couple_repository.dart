import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/models/models.dart';

/// Local-first store. Swap for Firebase later without changing UI.
class CoupleRepository {
  CoupleRepository(this._prefs);

  final SharedPreferences _prefs;
  final _uuid = const Uuid();

  static const _kUsers = 'users';
  static const _kSpaces = 'spaces';
  static const _kLetters = 'letters';
  static const _kCurrentUserId = 'currentUserId';
  static const _kPushEnabled = 'pushEnabled';

  String? get currentUserId => _prefs.getString(_kCurrentUserId);

  Future<void> setCurrentUserId(String? id) async {
    if (id == null) {
      await _prefs.remove(_kCurrentUserId);
    } else {
      await _prefs.setString(_kCurrentUserId, id);
    }
  }

  List<AppUser> _readUsers() {
    final raw = _prefs.getString(_kUsers);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => AppUser.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeUsers(List<AppUser> users) async {
    await _prefs.setString(
      _kUsers,
      jsonEncode(users.map((u) => u.toJson()).toList()),
    );
  }

  List<CoupleSpace> _readSpaces() {
    final raw = _prefs.getString(_kSpaces);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => CoupleSpace.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeSpaces(List<CoupleSpace> spaces) async {
    await _prefs.setString(
      _kSpaces,
      jsonEncode(spaces.map((s) => s.toJson()).toList()),
    );
  }

  List<Letter> _readLetters() {
    final raw = _prefs.getString(_kLetters);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Letter.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeLetters(List<Letter> letters) async {
    await _prefs.setString(
      _kLetters,
      jsonEncode(letters.map((l) => l.toJson()).toList()),
    );
  }

  AppUser? getUser(String id) {
    try {
      return _readUsers().firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  AppUser? get currentUser {
    final id = currentUserId;
    if (id == null) return null;
    return getUser(id);
  }

  Future<AppUser> signInGuest(String nickname) async {
    final users = _readUsers();
    final user = AppUser(id: _uuid.v4(), nickname: nickname.trim());
    users.add(user);
    await _writeUsers(users);
    await setCurrentUserId(user.id);
    return user;
  }

  Future<void> signOut() => setCurrentUserId(null);

  Future<AppUser> updateUser(AppUser user) async {
    final users = _readUsers();
    final idx = users.indexWhere((u) => u.id == user.id);
    if (idx < 0) throw StateError('user not found');
    users[idx] = user;
    await _writeUsers(users);
    return user;
  }

  CoupleSpace? getSpace(String id) {
    try {
      return _readSpaces().firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  CoupleSpace? spaceForUser(String userId) {
    final user = getUser(userId);
    if (user?.spaceId == null) return null;
    return getSpace(user!.spaceId!);
  }

  String _genInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<CoupleSpace> createSpace(String userId) async {
    final user = getUser(userId);
    if (user == null) throw StateError('not signed in');
    if (user.spaceId != null) {
      final existing = getSpace(user.spaceId!);
      if (existing != null) return existing;
    }

    final space = CoupleSpace(
      id: _uuid.v4(),
      inviteCode: _genInviteCode(),
      memberIds: [userId],
      pairedAt: DateTime.now(),
      anniversary: DateTime.now(),
    );
    final spaces = _readSpaces()..add(space);
    await _writeSpaces(spaces);
    await updateUser(user.copyWith(spaceId: space.id));
    return space;
  }

  Future<CoupleSpace> joinSpace(String userId, String inviteCode) async {
    final code = inviteCode.trim().toUpperCase();
    final spaces = _readSpaces();
    final idx = spaces.indexWhere((s) => s.inviteCode == code);
    if (idx < 0) throw StateError('邀请码无效');
    final space = spaces[idx];
    if (space.memberIds.contains(userId)) return space;
    if (space.isFull) throw StateError('这个空间已经满员啦');

    final updated = space.copyWith(memberIds: [...space.memberIds, userId]);
    spaces[idx] = updated;
    await _writeSpaces(spaces);

    final user = getUser(userId);
    if (user != null) {
      await updateUser(user.copyWith(spaceId: updated.id));
    }
    return updated;
  }

  /// Local demo: create a partner account already in your space.
  Future<AppUser> createDemoPartner(String myUserId, String partnerNickname) async {
    final me = getUser(myUserId);
    if (me?.spaceId == null) throw StateError('请先创建空间');
    var space = getSpace(me!.spaceId!);
    if (space == null) throw StateError('空间不存在');
    if (space.isFull) throw StateError('已配对');

    final partner = AppUser(
      id: _uuid.v4(),
      nickname: partnerNickname.trim(),
      mood: Mood.love,
      spaceId: space.id,
    );
    final users = _readUsers()..add(partner);
    await _writeUsers(users);

    space = space.copyWith(memberIds: [...space.memberIds, partner.id]);
    final spaces = _readSpaces();
    final si = spaces.indexWhere((s) => s.id == space!.id);
    spaces[si] = space;
    await _writeSpaces(spaces);
    return partner;
  }

  Future<void> unpair(String userId) async {
    final user = getUser(userId);
    if (user?.spaceId == null) return;
    final spaces = _readSpaces();
    final si = spaces.indexWhere((s) => s.id == user!.spaceId);
    if (si >= 0) {
      final space = spaces[si];
      final members = space.memberIds.where((id) => id != userId).toList();
      if (members.isEmpty) {
        spaces.removeAt(si);
      } else {
        spaces[si] = space.copyWith(memberIds: members);
        for (final mid in members) {
          final m = getUser(mid);
          if (m != null) await updateUser(m.copyWith(clearSpace: true));
        }
      }
      await _writeSpaces(spaces);
    }
    await updateUser(user!.copyWith(clearSpace: true));
  }

  AppUser? partnerOf(String userId) {
    final space = spaceForUser(userId);
    if (space == null) return null;
    for (final mid in space.memberIds) {
      if (mid != userId) return getUser(mid);
    }
    return null;
  }

  List<Letter> lettersForSpace(String spaceId) {
    final list = _readLetters().where((l) => l.spaceId == spaceId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<Letter> sendLetter({
    required String spaceId,
    required String fromUserId,
    required String body,
  }) async {
    final letter = Letter(
      id: _uuid.v4(),
      spaceId: spaceId,
      fromUserId: fromUserId,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    final letters = _readLetters()..add(letter);
    await _writeLetters(letters);
    return letter;
  }

  Future<void> markLetterRead(String letterId) async {
    final letters = _readLetters();
    final i = letters.indexWhere((l) => l.id == letterId);
    if (i < 0) return;
    letters[i] = letters[i].copyWith(read: true);
    await _writeLetters(letters);
  }

  bool get pushEnabled => _prefs.getBool(_kPushEnabled) ?? true;

  Future<void> setPushEnabled(bool value) =>
      _prefs.setBool(_kPushEnabled, value);

  /// Switch session to partner (same-device demo / testing widgets).
  Future<void> switchToUser(String userId) async {
    if (getUser(userId) == null) throw StateError('user missing');
    await setCurrentUserId(userId);
  }
}
