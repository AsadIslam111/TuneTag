import 'dart:convert';
import 'package:http/http.dart' as http;

class JioSaavnMetadata {
  final String title;
  final String artist;
  final String album;
  final String year;
  final String genre;
  final String trackNo;
  final String artworkUrl;
  final String thumbnailUrl;

  JioSaavnMetadata({
    required this.title,
    required this.artist,
    required this.album,
    required this.year,
    required this.genre,
    required this.trackNo,
    required this.artworkUrl,
    required this.thumbnailUrl,
  });

  factory JioSaavnMetadata.fromJson(Map<String, dynamic> json) {
    final title = _unescape(json['title'] as String? ?? '');
    final more = (json['more_info'] as Map<String, dynamic>?) ?? {};
    final album = _unescape(more['album'] as String? ?? json['album'] as String? ?? '');

    // Extract artist names
    String artist = '';
    final artistMap = more['artistMap'] as Map<String, dynamic>?;
    if (artistMap != null &&
        artistMap['primary_artists'] is List &&
        (artistMap['primary_artists'] as List).isNotEmpty) {
      final list = (artistMap['primary_artists'] as List)
          .map((a) => _unescape(a['name'] as String? ?? ''))
          .where((name) => name.isNotEmpty)
          .toList();
      artist = list.join(', ');
    }
    if (artist.isEmpty) {
      artist = _unescape(json['subtitle'] as String? ?? more['singers'] as String? ?? '');
    }

    final year = (json['year'] ?? more['year'] ?? '').toString();
    final genre = _unescape(json['language'] as String? ?? more['language'] as String? ?? '');

    final rawImage = json['image'] as String? ?? '';
    // Upgrade image to 500x500 high-res jpg
    final highResArt = rawImage
        .replaceAll('-150x150.webp', '-500x500.jpg')
        .replaceAll('-50x50.webp', '-500x500.jpg')
        .replaceAll('-150x150.jpg', '-500x500.jpg')
        .replaceAll('-50x50.jpg', '-500x500.jpg');

    return JioSaavnMetadata(
      title: title,
      artist: artist,
      album: album,
      year: year,
      genre: genre,
      trackNo: '',
      artworkUrl: highResArt.isNotEmpty ? highResArt : rawImage,
      thumbnailUrl: rawImage,
    );
  }

  static String _unescape(String text) {
    if (text.isEmpty) return '';
    return text
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&#039;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('\u0000', '')
        .trim();
  }
}

class JioSaavnService {
  static const String _searchUrl =
      'https://www.jiosaavn.com/api.php?__call=search.getResults&_format=json&_marker=0&api_version=4&ctx=android';

  static String sanitizeQuery(String query) {
    var cleaned = query.replaceAll(RegExp(r'\(.*?\)'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[.*?\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\b(feat|ft)\.?\s*.*$', caseSensitive: false), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty && query.trim().isNotEmpty) {
      cleaned = query.replaceAll(RegExp(r'[\[\]()]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return cleaned;
  }

  static Future<List<JioSaavnMetadata>> search(String query, {int limit = 15}) async {
    final sanitizedQuery = sanitizeQuery(query);
    if (sanitizedQuery.trim().isEmpty) return [];

    try {
      final uri = Uri.parse('$_searchUrl&q=${Uri.encodeComponent(sanitizedQuery)}&n=$limit&p=1');
      final resp = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K)',
      }).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        return results
            .map((item) => JioSaavnMetadata.fromJson(item as Map<String, dynamic>))
            .where((m) => m.title.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return [];
  }
}

