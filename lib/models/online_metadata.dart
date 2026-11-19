import '../services/itunes_service.dart';
import '../services/jiosaavn_service.dart';

class OnlineMetadata {
  final String title;
  final String artist;
  final String album;
  final String year;
  final String genre;
  final String trackNo;
  final String artworkUrl;
  final String thumbnailUrl;
  final String source; // 'JioSaavn' or 'iTunes'

  OnlineMetadata({
    required this.title,
    required this.artist,
    required this.album,
    required this.year,
    required this.genre,
    required this.trackNo,
    required this.artworkUrl,
    required this.thumbnailUrl,
    required this.source,
  });

  factory OnlineMetadata.fromJioSaavn(JioSaavnMetadata item) {
    return OnlineMetadata(
      title: item.title,
      artist: item.artist,
      album: item.album,
      year: item.year,
      genre: item.genre,
      trackNo: item.trackNo,
      artworkUrl: item.artworkUrl,
      thumbnailUrl: item.thumbnailUrl,
      source: 'JioSaavn',
    );
  }

  factory OnlineMetadata.fromItunes(ItunesMetadata item) {
    return OnlineMetadata(
      title: item.title,
      artist: item.artist,
      album: item.album,
      year: item.year,
      genre: item.genre,
      trackNo: item.trackNo,
      artworkUrl: item.artworkUrl,
      thumbnailUrl: item.thumbnailUrl,
      source: 'iTunes',
    );
  }
}

