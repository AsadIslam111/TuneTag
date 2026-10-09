import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunetag/models/track.dart';
import 'package:tunetag/services/itunes_service.dart';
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
}
