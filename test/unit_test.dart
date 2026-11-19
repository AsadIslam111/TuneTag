import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunetag/models/track.dart';
import 'package:tunetag/models/online_metadata.dart';
import 'package:tunetag/services/itunes_service.dart';
import 'package:tunetag/services/jiosaavn_service.dart';
import 'package:tunetag/services/tagger_service.dart';

void main() {
  group('Track Model Tests', () {
    test('Track missing fields identifies missing tags accurately', () {
      final track = Track(
        id: '1',
        filePath: '/music/song.mp3',
        filename: 'song.mp3',
        title: '',
        artist: 'Artist',
        album: '',
        year: '',
        hasCover: false,
      );

      expect(track.missingFields, containsAll(['Title', 'Album', 'Year', 'Cover']));
      expect(track.missingFields, isNot(contains('Artist')));
      expect(track.isOrganized, isFalse);
    });

    test('Track displayTitle falls back to filename without extension', () {
      final track = Track(
        id: '1',
        filePath: '/music/my_song.flac',
        filename: 'my_song.flac',
        title: '',
      );

      expect(track.displayTitle, 'my_song');
      expect(track.format, 'FLAC');
    });

    test('Track copyWith retains original properties when not overridden', () {
      final track = Track(
        id: '1',
        filePath: '/music/test.mp3',
        filename: 'test.mp3',
        title: 'Original Title',
        artist: 'Original Artist',
        coverBytes: Uint8List.fromList([1, 2, 3]),
        hasCover: true,
      );

      final updated = track.copyWith(title: 'New Title');
      expect(updated.title, 'New Title');
      expect(updated.artist, 'Original Artist');
      expect(updated.hasCover, isTrue);
      expect(updated.coverBytes, isNotNull);
    });
  });

  group('TaggerService Tests', () {
    test('generateFilename strips illegal characters and trailing dots/spaces', () {
      final track = Track(
        id: '1',
        filePath: '/storage/music/track.mp3',
        filename: 'track.mp3',
        title: 'Song: Name? <Special> / Edit.',
        artist: 'Artist * Test *',
        album: 'Album',
        year: '2024',
        trackNo: '5',
      );

      final generated = TaggerService.generateFilename(track);
      expect(generated.contains(':'), isFalse);
      expect(generated.contains('?'), isFalse);
      expect(generated.contains('<'), isFalse);
      expect(generated.contains('>'), isFalse);
      expect(generated.contains('/'), isFalse);
      expect(generated.contains('*'), isFalse);
      expect(generated.endsWith('.mp3'), isTrue);
      expect(generated.contains('..'), isFalse);
    });

    test('generateFilename preserves non-mp3 extensions', () {
      final track = Track(
        id: '1',
        filePath: '/storage/music/audio.flac',
        filename: 'audio.flac',
        title: 'Lossless Song',
        artist: 'Band',
      );

      final generated = TaggerService.generateFilename(track);
      expect(generated.endsWith('.flac'), isTrue);
    });
  });

  group('ItunesService Tests', () {
    test('sanitizeQuery removes feat/ft tags but preserves parenthesized song titles', () {
      expect(ItunesService.sanitizeQuery('Song Title feat. Drake'), 'Song Title');
      expect(ItunesService.sanitizeQuery('Song Title ft Cardi B'), 'Song Title');
      expect(ItunesService.sanitizeQuery('Track (Remix)'), 'Track');
      // When entire query is in parentheses, fallback preserves it
      expect(ItunesService.sanitizeQuery('(Midnight City)'), 'Midnight City');
      expect(ItunesService.sanitizeQuery('[Official Video]'), 'Official Video');
    });
  });

  group('JioSaavnService & OnlineMetadata Tests', () {
    test('sanitizeQuery cleans queries correctly', () {
      expect(JioSaavnService.sanitizeQuery('Abar Hashimukh feat. Shironamhin'), 'Abar Hashimukh');
      expect(JioSaavnService.sanitizeQuery('Tum Hi Ho (Aashiqui 2)'), 'Tum Hi Ho');
      expect(JioSaavnService.sanitizeQuery('[Purono Shei Diner Kotha]'), 'Purono Shei Diner Kotha');
    });

    test('JioSaavnMetadata parses and unescapes HTML entities and upgrades image resolution', () {
      final json = {
        'title': 'Abar Hashimukh &amp; &quot;Friends&#039;',
        'album': 'Bondho Janala',
        'year': '2006',
        'language': 'bengali',
        'image': 'https://c.saavncdn.com/123/Bondho-Janala-Bengali-2006-150x150.jpg',
        'more_info': {
          'artistMap': {
            'primary_artists': [
              {'name': 'Shironamhin'},
              {'name': 'Ziaur Rahman'},
            ],
          },
        },
      };

      final metadata = JioSaavnMetadata.fromJson(json);
      expect(metadata.title, 'Abar Hashimukh & "Friends\'');
      expect(metadata.artist, 'Shironamhin, Ziaur Rahman');
      expect(metadata.album, 'Bondho Janala');
      expect(metadata.year, '2006');
      expect(metadata.genre, 'bengali');
      expect(metadata.artworkUrl, 'https://c.saavncdn.com/123/Bondho-Janala-Bengali-2006-500x500.jpg');

      final online = OnlineMetadata.fromJioSaavn(metadata);
      expect(online.source, 'JioSaavn');
      expect(online.title, 'Abar Hashimukh & "Friends\'');
      expect(online.artworkUrl, contains('500x500.jpg'));
    });

    test('OnlineMetadata.fromItunes sets source and attributes accurately', () {
      final itunes = ItunesMetadata(
        title: 'Shape of You',
        artist: 'Ed Sheeran',
        album: '÷ (Divide)',
        year: '2017',
        genre: 'Pop',
        trackNo: '4',
        artworkUrl: 'https://is1-ssl.mzstatic.com/image/thumb/1000x1000bb.jpg',
        thumbnailUrl: 'https://is1-ssl.mzstatic.com/image/thumb/100x100bb.jpg',
      );

      final online = OnlineMetadata.fromItunes(itunes);
      expect(online.source, 'iTunes');
      expect(online.title, 'Shape of You');
      expect(online.artist, 'Ed Sheeran');
      expect(online.trackNo, '4');
    });
  });
}
