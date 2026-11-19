import 'dart:convert';
import 'package:http/http.dart' as http;
import 'lrclib_service.dart';

class SimpMusicResult {
  final bool found;
  final String plainLyrics;
  final String syncedLyrics;

  SimpMusicResult({
    required this.found,
    required this.plainLyrics,
    required this.syncedLyrics,
  });
}

class SimpMusicService {
  static const String _searchUrl = 'https://api-lyrics.simpmusic.org/v1/search';
  static const String _lyricsUrl = 'https://api-lyrics.simpmusic.org/v1/';
  static const Map<String, String> _headers = {
    'User-Agent': 'SimpMusicLyrics/1.0',
    'Accept': 'application/json',
  };

  static Future<SimpMusicResult> fetchLyrics(String rawArtist, String rawTitle) async {
    final parsed = LrclibService.parseArtistAndTitle(rawArtist, rawTitle);
    final artist = parsed.artist;
    final title = parsed.title;

    if (artist.isEmpty && title.isEmpty) {
      return SimpMusicResult(found: false, plainLyrics: '', syncedLyrics: '');
    }

    final cleanArtist = LrclibService.cleanString(artist);
    final cleanTitle = LrclibService.cleanString(title);

    try {
      // 1. Try clean query: "Title Artist"
      final cleanQuery = ('$cleanTitle $cleanArtist').trim();
      if (cleanQuery.isNotEmpty) {
        final res = await _searchAndFetch(cleanQuery);
        if (res.found) return res;
      }

      // 2. Try raw query if different
      final rawQuery = ('$title $artist').trim();
      if (rawQuery.isNotEmpty && rawQuery != cleanQuery) {
        final res = await _searchAndFetch(rawQuery);
        if (res.found) return res;
      }

      // 3. Try just clean title if artist was missing or noisy
      if (cleanTitle.isNotEmpty && cleanTitle != cleanQuery) {
        final res = await _searchAndFetch(cleanTitle);
        if (res.found) return res;
      }
    } catch (_) {}

    return SimpMusicResult(found: false, plainLyrics: '', syncedLyrics: '');
  }

  static Future<SimpMusicResult> _searchAndFetch(String query) async {
    try {
      final searchUri = Uri.parse('$_searchUrl?q=${Uri.encodeComponent(query)}&limit=5');
      final searchResp = await http.get(searchUri, headers: _headers).timeout(const Duration(seconds: 8));

      if (searchResp.statusCode == 200) {
        final searchData = jsonDecode(searchResp.body) as Map<String, dynamic>;
        final list = searchData['data'] as List<dynamic>? ?? [];

        for (final item in list) {
          final videoId = item['videoId'] as String?;
          if (videoId == null || videoId.isEmpty) continue;

          final lyricsUri = Uri.parse('$_lyricsUrl$videoId');
          final lyricsResp = await http.get(lyricsUri, headers: _headers).timeout(const Duration(seconds: 8));
          if (lyricsResp.statusCode == 200) {
            final lyricsData = jsonDecode(lyricsResp.body) as Map<String, dynamic>;
            final lyricsList = lyricsData['data'] as List<dynamic>? ?? [];
            if (lyricsList.isNotEmpty) {
              final first = lyricsList.first as Map<String, dynamic>;
              final plain = (first['plainLyric'] as String? ?? first['plainLyrics'] as String? ?? '').trim();
              final synced = (first['syncedLyrics'] as String? ?? '').trim();
              if (plain.isNotEmpty || synced.isNotEmpty) {
                return SimpMusicResult(found: true, plainLyrics: plain, syncedLyrics: synced);
              }
            }
          }
        }
      }
    } catch (_) {}
    return SimpMusicResult(found: false, plainLyrics: '', syncedLyrics: '');
  }
}
