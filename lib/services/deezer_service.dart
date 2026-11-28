import 'dart:convert';
import 'package:http/http.dart' as http;
import 'query_sanitizer.dart';

class DeezerMetadata {
  final int? albumId;
  final String title;
  final String artist;
  final String album;
  final String year;
  final String genre;
  final String trackNo;
  final String artworkUrl;
  final String thumbnailUrl;

  DeezerMetadata({
    this.albumId,
    required this.title,
    required this.artist,
    required this.album,
    required this.year,
    required this.genre,
    required this.trackNo,
    required this.artworkUrl,
    required this.thumbnailUrl,
  });

  factory DeezerMetadata.fromJson(Map<String, dynamic> json) {
    final artistObj = json['artist'] as Map<String, dynamic>?;
    final albumObj = json['album'] as Map<String, dynamic>?;

    final rawReleaseDate = albumObj?['release_date'] as String? ?? '';
    final year = rawReleaseDate.length >= 4 ? rawReleaseDate.substring(0, 4) : '';

    final highResArt = (albumObj?['cover_xl'] as String?) ??
        (albumObj?['cover_big'] as String?) ??
        (albumObj?['cover_medium'] as String?) ??
        '';
    final thumbArt = (albumObj?['cover_medium'] as String?) ??
        (albumObj?['cover_small'] as String?) ??
        highResArt;

    return DeezerMetadata(
      albumId: albumObj?['id'] as int?,
      title: (json['title'] as String? ?? '').replaceAll('\u0000', '').trim(),
      artist: (artistObj?['name'] as String? ?? '').replaceAll('\u0000', '').trim(),
      album: (albumObj?['title'] as String? ?? '').replaceAll('\u0000', '').trim(),
      year: year,
      genre: '',
      trackNo: (json['track_position'] ?? '').toString(),
      artworkUrl: highResArt,
      thumbnailUrl: thumbArt,
    );
  }
}

class DeezerService {
  static const String _searchUrl = 'https://api.deezer.com/search';
  static const String _albumUrl = 'https://api.deezer.com/album';

  static final Map<int, ({String year, String genre})> _albumCache = {};

  static String sanitizeQuery(String query) => QuerySanitizer.clean(query);

  static Future<List<DeezerMetadata>> search(String query, {int limit = 12}) async {
    final sanitizedQuery = sanitizeQuery(query);
    if (sanitizedQuery.isEmpty) return [];

    try {
      final uri = Uri.parse('$_searchUrl?q=${Uri.encodeComponent(sanitizedQuery)}&limit=$limit');
      final resp = await http.get(uri, headers: {
        'User-Agent': 'MP3TaggerFlutter/1.0',
      }).timeout(const Duration(seconds: 7));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final results = data['data'] as List<dynamic>? ?? [];
        return results
            .map((item) => DeezerMetadata.fromJson(item as Map<String, dynamic>))
            .where((m) => m.title.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Lazily fetches album release year and primary genre only when a user applies a track,
  /// avoiding N+1 API calls during search.
  static Future<({String year, String genre})> fetchAlbumDetails(int albumId) async {
    final cached = _albumCache[albumId];
    if (cached != null) return cached;

    try {
      final uri = Uri.parse('$_albumUrl/$albumId');
      final resp = await http.get(uri, headers: {
        'User-Agent': 'MP3TaggerFlutter/1.0',
      }).timeout(const Duration(seconds: 4));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final releaseDate = data['release_date'] as String? ?? '';
        final year = releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '';

        String genre = '';
        final genresObj = data['genres'] as Map<String, dynamic>?;
        final genresData = genresObj?['data'] as List<dynamic>?;
        if (genresData != null && genresData.isNotEmpty) {
          genre = ((genresData.first as Map<String, dynamic>)['name'] as String? ?? '').trim();
        }

        final entry = (year: year, genre: genre);
        if (_albumCache.length >= 50) {
          _albumCache.remove(_albumCache.keys.first);
        }
        _albumCache[albumId] = entry;
        return entry;
      }
    } catch (_) {}

    return (year: '', genre: '');
  }
}
