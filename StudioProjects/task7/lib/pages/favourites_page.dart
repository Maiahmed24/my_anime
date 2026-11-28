import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../models/anime.dart';
import '../../services/anime_service.dart';
import '../../services/auth_service.dart';
import '../../services/favourites_service.dart';
import '../../widgets/anime_card.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/error_view.dart';

class FavouritesPage extends StatefulWidget {
  const FavouritesPage({super.key, required this.auth, required this.favs});
  final AuthService auth;
  final FavouritesService favs;

  @override
  State<FavouritesPage> createState() => _FavouritesPageState();
}

class _FavouritesPageState extends State<FavouritesPage> {
  final _service = AnimeService();
  List<Anime> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    debugPrint('Favourites: initState');
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final ids = widget.favs.getIds();
    if (ids.isEmpty) {
      // Nothing saved: no request needed.
      setState(() {
        _items = [];
        _loading = false;
      });
      return;
    }

    try {
      // ONE request for all favourites: /anime?filter[id]=1,5,11
      final list = await _service.fetchByIds(ids);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : 'Something went wrong. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _remove(Anime anime) async {
    await widget.favs.remove(anime.id);
    if (!mounted) return;
    // Removed from the list right away.
    setState(() => _items.removeWhere((a) => a.id == anime.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      drawer: AppDrawer(auth: widget.auth, current: '/fav'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_items.isEmpty) {
      return Center(
        child: Text('No favourites yet', style: Theme.of(context).textTheme.titleMedium),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.52,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _items.length,
      itemBuilder: (context, i) {
        final anime = _items[i];
        return AnimeCard(anime: anime, isFav: true, onToggleFav: () => _remove(anime));
      },
    );
  }
}

