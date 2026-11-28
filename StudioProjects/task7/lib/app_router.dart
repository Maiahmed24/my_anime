import 'package:go_router/go_router.dart';

import 'pages/favourites_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';
import 'services/favourites_service.dart';

GoRouter buildRouter(AuthService auth, FavouritesService favs) {
  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final loggedIn = auth.currentUser != null;
      final onLogin = state.matchedLocation == '/login';
      if (!loggedIn && !onLogin) return '/login';
      if (loggedIn && onLogin) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (c, s) => LoginPage(auth: auth)),
      GoRoute(path: '/home', builder: (c, s) => HomePage(auth: auth, favs: favs)),
      GoRoute(path: '/fav', builder: (c, s) => FavouritesPage(auth: auth, favs: favs)),
    ],
  );
}