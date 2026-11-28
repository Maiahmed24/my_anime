import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../../models/anime.dart';

class AnimePage {
  final List<Anime> items;
  final bool hasNext; // true only if the response has links.next
  final int? count; // meta.count
  const AnimePage({required this.items, required this.hasNext, required this.count});
}

class AnimeService {
  static const pageSize = 20; // the maximum Kitsu allows
  // Ask only for what the screens show.
  static const _fields = 'canonicalTitle,averageRating,episodeCount,synopsis,posterImage';

  /// A page of anime, with optional text search and status filter.
  Future<AnimePage> fetch({int offset = 0, String? search, String? status}) async {
    final data = await _get({
      'page[limit]': pageSize,
      'page[offset]': offset,
      'fields[anime]': _fields,
      if (search != null && search.trim().isNotEmpty) 'filter[text]': search.trim(),
      if (status != null) 'filter[status]': status,
    });

    final links = data['links'];
    final meta = data['meta'];
    return AnimePage(
      items: _parse(data['data']),
      hasNext: links is Map && links['next'] != null,
      count: meta is Map && meta['count'] is num ? (meta['count'] as num).toInt() : null,
    );
  }

  /// ALL favourites in ONE request: GET /anime?filter[id]=1,5,11
  /// (Kitsu's max page size is 20, so we ask for at most 20 ids.)
  Future<List<Anime>> fetchByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final limited = ids.take(pageSize).toList();
    final data = await _get({
      'filter[id]': limited.join(','),
      'page[limit]': pageSize,
      'fields[anime]': _fields,
    });
    return _parse(data['data']);
  }

  Future<Map<String, dynamic>> _get(Map<String, dynamic> params) async {
    try {
      final res = await ApiClient.dio.get('/anime', queryParameters: params);
      final body = res.data;
      if (body is! Map<String, dynamic>) {
        throw ApiException('Unexpected response from the server.');
      }
      return body;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// One broken anime must never break the whole page.
  List<Anime> _parse(dynamic raw) {
    final list = <Anime>[];
    if (raw is! List) return list;
    for (final item in raw) {
      try {
        if (item is Map<String, dynamic>) list.add(Anime.fromJson(item));
      } catch (_) {
        // skip the broken item
      }
    }
    return list;
  }
}