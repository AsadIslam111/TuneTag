import 'dart:typed_data';

class Track {
  final String id;
  String filePath;
  String filename;
  String title;
  String artist;
  String album;
  String year;
  String genre;
  String trackNo;
  String discNo;
  String lyrics;
  bool hasCover;
  Uint8List? coverBytes;
  String? coverUrl;
  final String durationFormatted;
  final int bitrate;
  final double sizeMb;

  static String cleanString(String s) => s.replaceAll('\u0000', '').trim();

  Track({
    required this.id,
    required this.filePath,
    required this.filename,
    String title = '',
    String artist = '',
    String album = '',
    String year = '',
    String genre = '',
    String trackNo = '',
    String discNo = '',
    String lyrics = '',
    this.hasCover = false,
    this.coverBytes,
    this.coverUrl,
    this.durationFormatted = '0:00',
    this.bitrate = 320,
    this.sizeMb = 0.0,
  })  : title = cleanString(title),
        artist = cleanString(artist),
        album = cleanString(album),
        year = cleanString(year),
        genre = cleanString(genre),
        trackNo = cleanString(trackNo),
        discNo = cleanString(discNo),
        lyrics = cleanString(lyrics);

  String? _cachedDisplayTitle;
  String? _cachedFormat;
  List<String>? _cachedMissingFields;

  void invalidateCache() {
    _cachedDisplayTitle = null;
    _cachedFormat = null;
    _cachedMissingFields = null;
  }

  String get displayTitle {
    if (title.isNotEmpty) return title;
    if (_cachedDisplayTitle != null) return _cachedDisplayTitle!;
    final dotIndex = filename.lastIndexOf('.');
    _cachedDisplayTitle = dotIndex > 0 ? filename.substring(0, dotIndex) : filename;
    return _cachedDisplayTitle!;
  }

  String get displayArtist => artist.isNotEmpty ? artist : 'Unknown Artist';
  String get displayAlbum => album.isNotEmpty ? album : 'Unknown Album';

  String get format {
    if (_cachedFormat != null) return _cachedFormat!;
    final dotIndex = filename.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < filename.length - 1) {
      _cachedFormat = filename.substring(dotIndex + 1).toUpperCase();
    } else {
      _cachedFormat = 'MP3';
    }
    return _cachedFormat!;
  }

  List<String> get missingFields {
    if (_cachedMissingFields != null) return _cachedMissingFields!;
    final list = <String>[];
    if (title.isEmpty) list.add('Title');
    if (artist.isEmpty) list.add('Artist');
    if (album.isEmpty) list.add('Album');
    if (year.isEmpty) list.add('Year');
    if (!hasCover && coverBytes == null && coverUrl == null) list.add('Cover');
    _cachedMissingFields = list;
    return list;
  }

  bool get isOrganized => missingFields.isEmpty;

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    String? year,
    String? genre,
    String? trackNo,
    String? discNo,
    String? lyrics,
    String? filePath,
    String? filename,
    Uint8List? coverBytes,
    String? coverUrl,
  }) {
    return Track(
      id: id,
      filePath: filePath ?? this.filePath,
      filename: filename ?? this.filename,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      trackNo: trackNo ?? this.trackNo,
      discNo: discNo ?? this.discNo,
      lyrics: lyrics ?? this.lyrics,
      hasCover: coverBytes != null || coverUrl != null || hasCover,
      coverBytes: coverBytes ?? this.coverBytes,
      coverUrl: coverUrl ?? this.coverUrl,
      durationFormatted: durationFormatted,
      bitrate: bitrate,
      sizeMb: sizeMb,
    );
  }
}
