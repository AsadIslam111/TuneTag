import 'dart:convert';
import 'package:http/http.dart' as http;

class LrclibResult {
  final bool found;
  final String plainLyrics;
  final String syncedLyrics;

  LrclibResult({
    required this.found,
    required this.plainLyrics,
    required this.syncedLyrics,
  });
}

class LrclibService {
  static const String _getUrl = 'https://lrclib.net/api/get';
  static const String _searchUrl = 'https://lrclib.net/api/search';
  static const Map<String, String> _headers = {
    'User-Agent': 'MP3TaggerFlutter/1.0 (https://github.com/academic/mp3-tagger)',
  };

  static Future<LrclibResult> fetchLyrics(String artist, String title) async {
    final cleanArtist = artist.trim();
    final cleanTitle = title.trim();
    if (cleanArtist.isEmpty && cleanTitle.isEmpty) {
      return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
    }

    try {
      // 1. Try exact get endpoint
      final getUri = Uri.parse('$_getUrl?artist_name=${Uri.encodeComponent(cleanArtist)}&track_name=${Uri.encodeComponent(cleanTitle)}');
      final resp = await http.get(getUri, headers: _headers).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final plain = data['plainLyrics'] as String? ?? '';
        final synced = data['syncedLyrics'] as String? ?? '';
        if (plain.isNotEmpty || synced.isNotEmpty) {
          return LrclibResult(found: true, plainLyrics: plain, syncedLyrics: synced);
        }
      }

      // 2. Try search endpoint
      final searchUri = Uri.parse('$_searchUrl?artist_name=${Uri.encodeComponent(cleanArtist)}&track_name=${Uri.encodeComponent(cleanTitle)}');
      final searchResp = await http.get(searchUri, headers: _headers).timeout(const Duration(seconds: 8));

      if (searchResp.statusCode == 200) {
        final results = jsonDecode(searchResp.body) as List<dynamic>? ?? [];
        if (results.isNotEmpty) {
          final first = results.first as Map<String, dynamic>;
          final plain = first['plainLyrics'] as String? ?? '';
          final synced = first['syncedLyrics'] as String? ?? '';
          if (plain.isNotEmpty || synced.isNotEmpty) {
            return LrclibResult(found: true, plainLyrics: plain, syncedLyrics: synced);
          }
        }
      }
    } catch (_) {}

    return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
  }
}

