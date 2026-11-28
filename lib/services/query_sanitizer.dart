/// Shared search query sanitization utility for metadata & lyrics lookup.
/// Strips downloaded filename noise, bitrate watermarks, and placeholder tags
/// to maximize search hit rate across iTunes, Deezer, and JioSaavn.
class QuerySanitizer {
  static final RegExp _extRegex = RegExp(
    r'\.(mp3|flac|m4a|opus|ogg|wav|aac|oga|wma)$',
    caseSensitive: false,
  );
  static final RegExp _leadingTrackNoRegex = RegExp(r'^\d{1,3}[\s._-]+(?=\S)');
  static final RegExp _parensRegex = RegExp(r'\(.*?\)');
  static final RegExp _bracketsRegex = RegExp(r'\[.*?\]');
  static final RegExp _featRegex = RegExp(
    r'\b(feat|ft|featuring)\.?\s*.*$',
    caseSensitive: false,
  );
  static final RegExp _watermarkRegex = RegExp(
    r'\b(320\s*kbps|256\s*kbps|192\s*kbps|128\s*kbps|kbps|official\s*(music\s*)?(video|audio)|lyric(s)?\s*video|full\s*(song|audio|video)|pagalworld(\.com|\.pw)?|musicbd|fusionbd|mp3quack)\b',
    caseSensitive: false,
  );
  static final RegExp _placeholderRegex = RegExp(
    r'\b(unknown\s+artist|unknown\s+album|<unknown>|various\s+artists)\b',
    caseSensitive: false,
  );

  static String clean(String query) {
    if (query.trim().isEmpty) return '';

    var cleaned = query.replaceAll('\u0000', '').trim();
    cleaned = cleaned.replaceAll(_extRegex, '');
    cleaned = cleaned.replaceAll('_', ' ');
    cleaned = cleaned.replaceAll(_placeholderRegex, ' ');
    cleaned = cleaned.replaceAll(_watermarkRegex, ' ');
    cleaned = cleaned.replaceAll(_parensRegex, '');
    cleaned = cleaned.replaceAll(_bracketsRegex, '');
    cleaned = cleaned.replaceAll(_featRegex, '');
    cleaned = cleaned.replaceAll(_leadingTrackNoRegex, '');
    cleaned = cleaned.replaceAll(RegExp(r'\s*[-–|]+\s*'), ' ');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    // If stripping brackets/parentheses emptied a wrapped title like "(Midnight City)",
    // recover the inner text.
    if (cleaned.isEmpty && query.trim().isNotEmpty) {
      cleaned = query
          .replaceAll('\u0000', '')
          .replaceAll(_extRegex, '')
          .replaceAll('_', ' ')
          .replaceAll(RegExp(r'[\[\]()]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    return cleaned;
  }
}
