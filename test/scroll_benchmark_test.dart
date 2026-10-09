import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunetag/models/track.dart';
import 'package:tunetag/screens/library_screen.dart';

void main() {
  testWidgets('List Scroll Performance Benchmark & Frame Timing Test', (WidgetTester tester) async {
    // 1. Generate 250 realistic track items to simulate a large music collection
    final mockTracks = List.generate(250, (index) {
      final isEven = index % 2 == 0;
      final hasMissing = index % 3 == 0;
      return Track(
        id: 'track_$index',
        filePath: '/storage/emulated/0/Music/track_$index.mp3',
        filename: 'song_$index.mp3',
        title: hasMissing ? '' : 'Song Title #$index',
        artist: isEven ? 'Artist ${index % 10}' : '',
        album: 'Album ${index % 15}',
        year: '202${index % 5}',
        genre: 'Rock',
        durationFormatted: '3:${(index % 60).toString().padLeft(2, '0')}',
        bitrate: 320,
        sizeMb: 7.5,
      );
    });

    // 2. Render LibraryScreen inside MaterialApp
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: LibraryScreen(tracks: mockTracks),
      ),
    );
    await tester.pumpAndSettle();

    final listFinder = find.byType(ListView);
    expect(listFinder, findsOneWidget);

    // 3. Track frame rendering timings during rapid scroll flings
    final frameDurations = <double>[];
    final stopwatch = Stopwatch();

    // Helper to simulate a fling gesture with intermediate frame timing capture
    Future<void> performScrollFling(Offset offset) async {
      final gesture = await tester.startGesture(tester.getCenter(listFinder));
      await gesture.moveBy(offset);
      await gesture.up();

      // Sample frames during velocity-decay physics animation
      for (int i = 0; i < 40; i++) {
        stopwatch.reset();
        stopwatch.start();
        await tester.pump(const Duration(milliseconds: 16));
        stopwatch.stop();
        frameDurations.add(stopwatch.elapsedMicroseconds / 1000.0);
      }
    }

    // 4. Execute rapid scroll gestures up and down (simulating user fling scrolling)
    // Scroll Down rapidly
    await performScrollFling(const Offset(0, -600));
    await performScrollFling(const Offset(0, -800));
    await performScrollFling(const Offset(0, -1000));

    // Scroll Up rapidly
    await performScrollFling(const Offset(0, 800));
    await performScrollFling(const Offset(0, 1000));

    await tester.pumpAndSettle();

    // 5. Compute performance metrics
    expect(frameDurations, isNotEmpty);
    frameDurations.sort();

    final totalFrames = frameDurations.length;
    final avgDuration = frameDurations.reduce((a, b) => a + b) / totalFrames;
    final minDuration = frameDurations.first;
    final maxDuration = frameDurations.last;
    final p95Index = (totalFrames * 0.95).floor();
    final p95Duration = frameDurations[p95Index];
    final jankFrames = frameDurations.where((d) => d > 16.6).length;
    final jankRate = (jankFrames / totalFrames) * 100.0;

    debugPrint('====================================================');
    debugPrint('  SCROLL BENCHMARK RESULTS (250 items list)        ');
    debugPrint('====================================================');
    debugPrint('  Total Frames Sampled: $totalFrames');
    debugPrint('  Average Frame Time:   ${avgDuration.toStringAsFixed(3)} ms');
    debugPrint('  Min Frame Time:       ${minDuration.toStringAsFixed(3)} ms');
    debugPrint('  95th Percentile:      ${p95Duration.toStringAsFixed(3)} ms');
    debugPrint('  Max Frame Time:       ${maxDuration.toStringAsFixed(3)} ms');
    debugPrint('  Jank Frames (>16.6ms):$jankFrames (${jankRate.toStringAsFixed(1)}%)');
    debugPrint('====================================================');

    // Assert that 95% of frames render comfortably under the 16.6ms 60fps frame budget
    expect(p95Duration, lessThan(16.6), reason: '95th percentile frame time should be within 16.6ms budget');
  });
}
