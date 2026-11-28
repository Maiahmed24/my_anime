import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../models/anime.dart';
import '../../services/anime_service.dart';
import '../../services/auth_service.dart';
import '../../services/favourites_service.dart';
import '../../widgets/anime_card.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/error_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.auth, required this.favs});
  final AuthService auth;
  final FavouritesService favs;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Set to 'upcoming' to test null fields (averageRating / coverImage = null).
  static const String? _status = null;

  final _service = AnimeService();
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  final List<Anime> _items = [];
  // A local COPY of the favourites (this is what Part C is about).
  late Set<String> _favIds;

  bool _loading = false;
  bool _hasMore = true;
  int _offset = 0;
  String? _error;
  String _query = '';
  int _requestId = 0; // ignore stale responses (e.g. old search results)

  @override
  void initState() {
    super.initState();
    debugPrint('Home: initState');
    _favIds = widget.favs.getIds().toSet();
    _scroll.addListener(_onScroll);
    _load(refresh: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) _load();
  }

  /// [refresh] starts again from page 1. [clear] also empties the grid at once.
  Future<void> _load({bool refresh = false, bool clear = false}) async {
    // No double requests, and stop at the end.
    if (!refresh && (_loading || !_hasMore)) return;

    setState(() {
      if (refresh) {
        _requestId++;
        _offset = 0;
        _hasMore = true;
        _error = null;
        if (clear) _items.clear();
      }
      _loading = true;
    });

    final myId = _requestId;
    final query = _query;
    final offset = _offset;

    try {
      final page = await _service.fetch(offset: offset, search: query, status: _status);
      if (!mounted || myId != _requestId) return;
      setState(() {
        if (refresh) _items.clear();
        _items.addAll(page.items);
        _offset = offset + AnimeService.pageSize;
        _hasMore = page.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || myId != _requestId) return;
      final message = e is ApiException ? e.message : 'Something went wrong. Please try again.';
      final firstPage = _items.isEmpty;
      setState(() {
        _loading = false;
        if (firstPage) _error = message;
      });
      if (!firstPage) {
        // Page 2+ failed: SnackBar. Scrolling again retries.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  void _onSearchChanged(String text) {
    setState(() {}); // refresh the clear (X) button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _query = text.trim();
      _load(refresh: true, clear: true);
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _debounce?.cancel();
    setState(() => _query = '');
    _load(refresh: true, clear: true); // brings back the full list
  }

  Future<void> _toggleFav(Anime anime) async {
    await widget.favs.toggle(anime.id);
    if (!mounted) return;
    setState(() {
      _favIds.contains(anime.id) ? _favIds.remove(anime.id) : _favIds.add(anime.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MyAnime')),
      drawer: AppDrawer(auth: widget.auth, current: '/home'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search anime...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.clear), onPressed: _clearSearch),
                border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
                isDense: true,
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error!, onRetry: () => _load(refresh: true, clear: true));
    }
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                _query.isNotEmpty ? 'No results for "$_query"' : 'No anime found',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(8),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.52,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _items.length,
              itemBuilder: (context, i) {
                final anime = _items[i];
                return AnimeCard(
                  anime: anime,
                  isFav: _favIds.contains(anime.id),
                  onToggleFav: () => _toggleFav(anime),
                );
              },
            ),
          ),
          if (_loading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}