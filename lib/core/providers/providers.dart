import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/couple_repository.dart';
import '../../services/widget_sync.dart';
import '../models/models.dart';

final sharedPrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main');
});

final coupleRepositoryProvider = Provider<CoupleRepository>((ref) {
  return CoupleRepository(ref.watch(sharedPrefsProvider));
});

final sessionProvider =
    StateNotifierProvider<SessionNotifier, AsyncValue<AppUser?>>((ref) {
  return SessionNotifier(ref);
});

class SessionNotifier extends StateNotifier<AsyncValue<AppUser?>> {
  SessionNotifier(this._ref) : super(const AsyncValue.loading()) {
    _bootstrap();
  }

  final Ref _ref;
  CoupleRepository get _repo => _ref.read(coupleRepositoryProvider);

  Future<void> _bootstrap() async {
    try {
      final user = await _repo.bootstrap();
      state = AsyncValue.data(user);
      await _repo.refreshLetters();
      _ref.read(lettersTickProvider.notifier).state++;
      await _syncWidget();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final user = await _repo.bootstrap();
      state = AsyncValue.data(user);
      await _repo.refreshLetters();
      _ref.read(lettersTickProvider.notifier).state++;
      await _syncWidget();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refreshLetters() async {
    await _repo.refreshLetters();
    _ref.read(lettersTickProvider.notifier).state++;
    await _syncWidget();
  }

  Future<void> signInGuest(String nickname) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.signInGuest(nickname);
      state = AsyncValue.data(user);
      await _syncWidget();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncValue.data(null);
  }

  Future<void> setMood(Mood mood) async {
    final user = _repo.currentUser;
    if (user == null) return;
    await _repo.updateUser(user.copyWith(mood: mood));
    await refresh();
  }

  Future<CoupleSpace> createSpace() async {
    final user = _repo.currentUser;
    if (user == null) throw StateError('未登录');
    final space = await _repo.createSpace(user.id);
    await refresh();
    return space;
  }

  Future<CoupleSpace> joinSpace(String code) async {
    final user = _repo.currentUser;
    if (user == null) throw StateError('未登录');
    final space = await _repo.joinSpace(user.id, code);
    await refresh();
    return space;
  }

  Future<void> demoPair(String partnerNickname) async {
    final user = _repo.currentUser;
    if (user == null) throw StateError('未登录');
    if (user.spaceId == null) await _repo.createSpace(user.id);
    await _repo.createDemoPartner(_repo.currentUser!.id, partnerNickname);
    await refresh();
  }

  Future<void> unpair() async {
    final user = _repo.currentUser;
    if (user == null) return;
    await _repo.unpair(user.id);
    await refresh();
  }

  Future<Letter> sendLetter(String body) async {
    final user = _repo.currentUser;
    if (user?.spaceId == null) throw StateError('尚未配对');
    final letter = await _repo.sendLetter(
      spaceId: user!.spaceId!,
      fromUserId: user.id,
      body: body,
    );
    await _repo.refreshLetters();
    _ref.read(lettersTickProvider.notifier).state++;
    await _syncWidget();
    return letter;
  }

  Future<void> switchToPartner() async {
    final user = _repo.currentUser;
    if (user == null) return;
    final partner = _repo.partnerOf(user.id);
    if (partner == null) throw StateError('还没有另一半');
    await _repo.switchToUser(partner.id);
    await refresh();
  }

  Future<void> _syncWidget() async {
    final me = _repo.currentUser;
    if (me == null) return;
    final space = _repo.spaceForUser(me.id);
    final partner = _repo.partnerOf(me.id);
    Letter? latestFromPartner;
    if (space != null && partner != null) {
      final letters = _repo.lettersForSpace(space.id);
      for (final l in letters) {
        if (l.fromUserId == partner.id) {
          latestFromPartner = l;
          break;
        }
      }
    }
    await WidgetSync.sync(
      me: me,
      partner: partner,
      space: space,
      latestFromPartner: latestFromPartner,
    );
  }
}

final spaceProvider = Provider<CoupleSpace?>((ref) {
  final user = ref.watch(sessionProvider).valueOrNull;
  if (user?.spaceId == null) return null;
  return ref.watch(coupleRepositoryProvider).getSpace(user!.spaceId!);
});

final partnerProvider = Provider<AppUser?>((ref) {
  final user = ref.watch(sessionProvider).valueOrNull;
  if (user == null) return null;
  return ref.watch(coupleRepositoryProvider).partnerOf(user.id);
});

final lettersTickProvider = StateProvider<int>((ref) => 0);

final lettersProvider = Provider<List<Letter>>((ref) {
  ref.watch(sessionProvider);
  ref.watch(lettersTickProvider);
  final user = ref.watch(coupleRepositoryProvider).currentUser;
  if (user?.spaceId == null) return [];
  return ref.watch(coupleRepositoryProvider).lettersForSpace(user!.spaceId!);
});
