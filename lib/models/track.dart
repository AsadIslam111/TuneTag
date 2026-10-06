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

  Track({
    required this.id,
    required this.filePath,
    required this.filename,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.year = '',
    this.genre = '',
    this.trackNo = '',
    this.discNo = '',
    this.lyrics = '',
    this.hasCover = false,
    this.coverBytes,
    this.coverUrl,
    this.durationFormatted = '0:00',
    this.bitrate = 320,
    this.sizeMb = 0.0,
  });

  String get displayTitle {
    if (title.isNotEmpty) return title;
    final dotIndex = filename.lastIndexOf('.');
    return dotIndex > 0 ? filename.substring(0, dotIndex) : filename;
  }
  String get displayArtist => artist.isNotEmpty ? artist : 'Unknown Artist';
  String get displayAlbum => album.isNotEmpty ? album : 'Unknown Album';
  String get format {
    final dotIndex = filename.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < filename.length - 1) {
      return filename.substring(dotIndex + 1).toUpperCase();
    }
    return 'MP3';
  }

  List<String> get missingFields {
    final list = <String>[];
    if (title.isEmpty) list.add('Title');
    if (artist.isEmpty) list.add('Artist');
    if (album.isEmpty) list.add('Album');
    if (year.isEmpty) list.add('Year');
    if (!hasCover && coverBytes == null && coverUrl == null) list.add('Cover');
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
