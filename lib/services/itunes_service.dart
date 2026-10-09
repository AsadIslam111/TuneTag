import 'dart:convert';
import 'package:http/http.dart' as http;

class ItunesMetadata {
  final String title;
  final String artist;
  final String album;
  final String year;
  final String genre;
  final String trackNo;
  final String artworkUrl;
  final String thumbnailUrl;

  ItunesMetadata({
    required this.title,
    required this.artist,
    required this.album,
    required this.year,
    required this.genre,
    required this.trackNo,
    required this.artworkUrl,
    required this.thumbnailUrl,
  });

  factory ItunesMetadata.fromJson(Map<String, dynamic> json) {
    final rawArt = json['artworkUrl100'] as String? ?? '';
    final highResArt = rawArt.replaceAll('100x100bb.jpg', '1000x1000bb.jpg');
    final releaseDate = json['releaseDate'] as String? ?? '';
    final year = releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '';

    return ItunesMetadata(
      title: json['trackName'] as String? ?? '',
      artist: json['artistName'] as String? ?? '',
      album: json['collectionName'] as String? ?? '',
      year: year,
      genre: json['primaryGenreName'] as String? ?? '',
      trackNo: (json['trackNumber'] ?? '').toString(),
      artworkUrl: highResArt.isNotEmpty ? highResArt : rawArt,
      thumbnailUrl: rawArt,
    );
  }
}

class ItunesService {
  static const String _searchUrl = 'https://itunes.apple.com/search';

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

  static Future<List<ItunesMetadata>> search(String query, {int limit = 25}) async {
    final sanitizedQuery = sanitizeQuery(query);
    if (sanitizedQuery.trim().isEmpty) return [];

    try {
      final uri = Uri.parse('$_searchUrl?term=${Uri.encodeComponent(sanitizedQuery)}&entity=song&limit=$limit&explicit=Yes&country=US');
      final resp = await http.get(uri, headers: {
        'User-Agent': 'MP3TaggerFlutter/1.0',
      }).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        var mappedResults = results.map((item) => ItunesMetadata.fromJson(item as Map<String, dynamic>)).toList();
        
        final lowerQuery = sanitizedQuery.toLowerCase();
        
        // Smart Sort: prioritize tracks whose exact title is contained within the search query
        mappedResults.sort((a, b) {
          final aTitle = a.title.toLowerCase();
          final bTitle = b.title.toLowerCase();
          
          final aExact = aTitle.isNotEmpty && lowerQuery.contains(aTitle);
          final bExact = bTitle.isNotEmpty && lowerQuery.contains(bTitle);
          
          if (aExact && !bExact) return -1;
          if (!aExact && bExact) return 1;
          return 0; // retain original Apple popularity order
        });
        
        return mappedResults;
      }
    } catch (e) {
      // Return empty on network timeout or failure
    }
    return [];
  }
}

