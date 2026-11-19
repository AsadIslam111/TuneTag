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

  /// Cleans titles and artists by removing common metadata noise
  static String cleanString(String input) {
    var s = input.trim();
    if (s.isEmpty) return '';

    // Remove file extensions
    s = s.replaceAll(RegExp(r'\.(mp3|m4a|flac|wav|aac|ogg|wma)$', caseSensitive: false), '');
    // Remove leading track numbers like "01. ", "01 - ", "1 "
    s = s.replaceAll(RegExp(r'^\d+[\s.-]+'), '');
    // Remove square brackets and contents: [Official Video], [HQ], etc.
    s = s.replaceAll(RegExp(r'\[.*?\]'), '');
    // Remove common video/version parentheticals
    s = s.replaceAll(
      RegExp(r'\((official\s*(music\s*)?video|official\s*audio|lyric\s*video|audio|lyrics|visualizer|clip\s*officiel|video\s*clip|remaster(ed)?(\s*\d+)?|live(\s*at\s*.*)?|deluxe(\s*edition)?|bonus\s*track)\)', caseSensitive: false),
      '',
    );
    // Remove (feat. ...) or (ft. ...)
    s = s.replaceAll(RegExp(r'\((feat|ft|with)\.?\s*.*?\)', caseSensitive: false), '');
    // Remove trailing ft. / feat.
    s = s.replaceAll(RegExp(r'\b(feat|ft)\.?\s*.*$', caseSensitive: false), '');
    // Normalize spaces
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Parses "Artist - Title" if one of the fields is empty
  static ({String artist, String title}) parseArtistAndTitle(String rawArtist, String rawTitle) {
    var a = rawArtist.trim();
    var t = rawTitle.trim();

    if (a.isEmpty && t.contains(' - ')) {
      final parts = t.split(' - ');
      if (parts.length >= 2) {
        a = parts[0].trim();
        t = parts.sublist(1).join(' - ').trim();
      }
    } else if (t.isEmpty && a.contains(' - ')) {
      final parts = a.split(' - ');
      if (parts.length >= 2) {
        a = parts[0].trim();
        t = parts.sublist(1).join(' - ').trim();
      }
    }

    return (artist: a, title: t);
  }

  static Future<LrclibResult> fetchLyrics(String rawArtist, String rawTitle) async {
    final parsed = parseArtistAndTitle(rawArtist, rawTitle);
    final artist = parsed.artist;
    final title = parsed.title;

    if (artist.isEmpty && title.isEmpty) {
      return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
    }

    final cleanArtist = cleanString(artist);
    final cleanTitle = cleanString(title);

    try {
      // 1. Try exact get endpoint with cleaned strings
      if (cleanArtist.isNotEmpty && cleanTitle.isNotEmpty) {
        final res = await _tryGet(cleanArtist, cleanTitle);
        if (res.found) return res;
      }

      // 2. Try exact get endpoint with original strings (if different)
      if (artist != cleanArtist || title != cleanTitle) {
        final res = await _tryGet(artist, title);
        if (res.found) return res;
      }

      // 3. Try fuzzy search with cleaned query: "Title Artist"
      final cleanQuery = ('$cleanTitle $cleanArtist').trim();
      if (cleanQuery.isNotEmpty) {
        final res = await _trySearchQ(cleanQuery);
        if (res.found) return res;
      }

      // 4. Try fuzzy search with raw query
      final rawQuery = ('$title $artist').trim();
      if (rawQuery.isNotEmpty && rawQuery != cleanQuery) {
        final res = await _trySearchQ(rawQuery);
        if (res.found) return res;
      }
    } catch (_) {}

    return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
  }

  static Future<LrclibResult> _tryGet(String artist, String title) async {
    try {
      final uri = Uri.parse('$_getUrl?artist_name=${Uri.encodeComponent(artist)}&track_name=${Uri.encodeComponent(title)}');
      final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final plain = (data['plainLyrics'] as String? ?? '').trim();
        final synced = (data['syncedLyrics'] as String? ?? '').trim();
        if (plain.isNotEmpty || synced.isNotEmpty) {
          return LrclibResult(found: true, plainLyrics: plain, syncedLyrics: synced);
        }
      }
    } catch (_) {}
    return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
  }

  static Future<LrclibResult> _trySearchQ(String query) async {
    try {
      final uri = Uri.parse('$_searchUrl?q=${Uri.encodeComponent(query)}');
      final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final results = jsonDecode(resp.body) as List<dynamic>? ?? [];
        for (final item in results.take(5)) {
          final data = item as Map<String, dynamic>;
          final plain = (data['plainLyrics'] as String? ?? '').trim();
          final synced = (data['syncedLyrics'] as String? ?? '').trim();
          if (plain.isNotEmpty || synced.isNotEmpty) {
            return LrclibResult(found: true, plainLyrics: plain, syncedLyrics: synced);
          }
        }
      }
    } catch (_) {}
    return LrclibResult(found: false, plainLyrics: '', syncedLyrics: '');
  }
}
