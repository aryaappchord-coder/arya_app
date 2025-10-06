import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/auth/sign_in_page.dart';
import 'screens/auth/register_page.dart';
import 'screens/songs/songs_page.dart';
import 'screens/songs/song_detail_page.dart';
import 'screens/profile/profile_page.dart';
import 'screens/diag/diag_page.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _subscription;
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

GoRouter buildRouter() {
  final auth = FirebaseAuth.instance;

  return GoRouter(
    initialLocation: '/songs',
    refreshListenable: GoRouterRefreshStream(auth.authStateChanges()),
    redirect: (context, state) {
      final loggedIn = auth.currentUser != null;
      final isAuthRoute = state.matchedLocation == '/signin' || state.matchedLocation == '/register';
      if (!loggedIn && !isAuthRoute) return '/signin';
      if (loggedIn && isAuthRoute) return '/songs';
      return null;
    },
    routes: [
      GoRoute(path: '/signin', builder: (c, s) => const SignInPage()),
      GoRoute(path: '/register', builder: (c, s) => const RegisterPage()),
      GoRoute(path: '/songs', builder: (c, s) => const SongsPage()),
      GoRoute(path: '/song/:id', builder: (c, s) => SongDetailPage(songId: s.pathParameters['id']!)),
      GoRoute(path: '/profile', builder: (c, s) => const ProfilePage()),
      GoRoute(path: '/u/:uid', builder: (c, s) => ProfilePage(viewUid: s.pathParameters['uid'])),
      GoRoute(path: '/diag', builder: (c, s) => const DiagPage()),
    ],
  );
}
