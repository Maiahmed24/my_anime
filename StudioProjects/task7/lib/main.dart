import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_router.dart';
import 'services/auth_service.dart';
import 'services/favourites_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load prefs BEFORE runApp so the GoRouter redirect can be synchronous.
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthService(prefs);
  final favs = FavouritesService(prefs, auth);
  runApp(MyAnimeApp(router: buildRouter(auth, favs)));
}

class MyAnimeApp extends StatelessWidget {
  const MyAnimeApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MyAnime',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      routerConfig: router,
    );
  }
}
