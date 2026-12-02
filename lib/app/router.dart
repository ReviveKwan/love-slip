import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/providers.dart';
import '../features/auth/login_page.dart';
import '../features/home/home_shell.dart';
import '../features/legal/legal_page.dart';
import '../features/pair/pair_page.dart';

class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(sessionProvider, (_, __) => refresh.ping());

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      if (session.isLoading) return null;

      final loggedIn = session.valueOrNull != null;
      final loc = state.matchedLocation;
      final onLogin = loc == '/login';
      final onLegal = loc.startsWith('/legal');

      if (onLegal) return null;
      if (!loggedIn && !onLogin) return '/login';

      final user = session.valueOrNull;
      final hasSpace = user?.spaceId != null;
      final hasPartner = user != null &&
          ref.read(coupleRepositoryProvider).partnerOf(user.id) != null;

      if (loggedIn && onLogin) {
        return hasSpace ? '/app' : '/pair';
      }
      // 已有另一半仍停在配对页时，强制进首页
      if (loggedIn && loc == '/pair' && hasPartner) {
        return '/app';
      }
      if (loggedIn && loc == '/app' && !hasSpace) {
        return '/pair';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/pair', builder: (_, __) => const PairPage()),
      GoRoute(path: '/app', builder: (_, __) => const HomeShell()),
      GoRoute(
        path: '/legal/:type',
        builder: (_, state) =>
            LegalPage(type: state.pathParameters['type'] ?? 'privacy'),
      ),
    ],
  );
});
