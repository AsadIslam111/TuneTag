import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import '../models/track.dart';
import '../services/tagger_service.dart';
import '../services/itunes_service.dart';
import '../services/lrclib_service.dart';

class BatchTagEditorScreen extends StatefulWidget {
  final List<Track> selectedTracks;

  const BatchTagEditorScreen({super.key, required this.selectedTracks});

  @override
  State<BatchTagEditorScreen> createState() => _BatchTagEditorScreenState();
}

class _BatchTagEditorScreenState extends State<BatchTagEditorScreen> {
  late List<Track> _tracks;
  final TextEditingController _artistController = TextEditingController();
  final TextEditingController _albumController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _genreController = TextEditingController();
  String? _batchCoverUrl;
  bool _alsoRenameFiles = false;
  bool _showPerTrackTitles = false;

  // Per-track title controllers
  final Map<String, TextEditingController> _titleControllers = {};

  @override
  void initState() {
    super.initState();
    _tracks = List.from(widget.selectedTracks);
    // Initialize per-track title controllers
    for (final t in _tracks) {
      _titleControllers[t.id] = TextEditingController(text: t.title);
    }
  }

  @override
  void dispose() {
    _artistController.dispose();
    _albumController.dispose();
    _yearController.dispose();
    _genreController.dispose();
    for (final c in _titleControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _isSaving = false;

  void _openItunesSearchModal() {
    final query = ('${_artistController.text} ${_albumController.text}').trim();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _BatchItunesSearchBottomSheet(
        initialQuery: query,
        onSelect: (item) {
          setState(() {
            _artistController.text = item.artist;
            _albumController.text = item.album;
            _yearController.text = item.year;
            _genreController.text = item.genre;
            if (item.artworkUrl.isNotEmpty) _batchCoverUrl = item.artworkUrl;
          });
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Applied iTunes metadata & cover art!')),
          );
        },
      ),
    );
  }

  /// Auto-number tracks sequentially based on their current list order
  void _autoNumberTracks() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.format_list_numbered, color: Theme.of(context).colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            const Flexible(
              child: Text('Auto-Number Tracks', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Text(
          'Assign sequential track numbers (1, 2, 3...) to all ${_tracks.length} selected tracks based on their current order?',
          style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.outline)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () {
              for (int i = 0; i < _tracks.length; i++) {
                _tracks[i].trackNo = (i + 1).toString();
              }
              Navigator.pop(ctx);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 18),
                      const SizedBox(width: 8),
                      Text('Numbered ${_tracks.length} tracks (1–${_tracks.length})'),
                    ],
                  ),
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              );
            },
            child: const Text('Number Tracks', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Batch fetch lyrics for all tracks via LRCLIB
  Future<void> _batchFetchLyrics() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.lyrics, color: Theme.of(context).colorScheme.secondary, size: 22),
            const SizedBox(width: 10),
            const Flexible(
              child: Text('Batch Fetch Lyrics', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fetch lyrics from LRCLIB for all ${_tracks.length} tracks? Only tracks with an artist and title will be searched.',
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Existing lyrics will NOT be overwritten.',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.outline)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              foregroundColor: Theme.of(context).colorScheme.onSecondary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Fetch All', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Show progress dialog
    int foundCount = 0;
    int processedCount = 0;
    final totalCount = _tracks.length;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Start fetching lyrics in background
            if (processedCount == 0) {
              _runBatchLyricsFetch(totalCount, (processed, found) {
                if (!mounted) return;
                setDialogState(() {
                  processedCount = processed;
                  foundCount = found;
                });
                if (processed >= totalCount) {
                  Navigator.pop(ctx);
                }
              });
            }

            final progress = totalCount > 0 ? processedCount / totalCount : 0.0;

            return AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  CircularProgressIndicator(
                    value: progress > 0 ? progress : null,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Fetching lyrics... $processedCount/$totalCount',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$foundCount lyrics found so far',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress > 0 ? progress : null,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                      color: Theme.of(context).colorScheme.secondary,
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _runBatchLyricsFetch(int totalCount, void Function(int processed, int found) onProgress) async {
    int processed = 0;
    int found = 0;

    for (final t in _tracks) {
      // Get title from the per-track controller if available
      final title = _titleControllers[t.id]?.text.trim() ?? t.title;
      final artist = _artistController.text.trim().isNotEmpty
          ? _artistController.text.trim()
          : t.artist;

      if (artist.isNotEmpty && title.isNotEmpty && t.lyrics.isEmpty) {
        try {
          final res = await LrclibService.fetchLyrics(artist, title);
          if (res.found) {
            final lyrics = res.syncedLyrics.isNotEmpty ? res.syncedLyrics : res.plainLyrics;
            t.lyrics = lyrics;
            found++;
          }
        } catch (_) {}
      }
      processed++;
      onProgress(processed, found);
    }

    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.lyrics, color: Theme.of(context).colorScheme.secondary, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('Lyrics fetched: $found of $totalCount tracks')),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
    }
  }

  Future<void> _applyBatchTags() async {
    final artist = _artistController.text.trim();
    final album = _albumController.text.trim();
    final year = _yearController.text.trim();
    final genre = _genreController.text.trim();

    if (_alsoRenameFiles) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.drive_file_rename_outline, color: Theme.of(context).colorScheme.primary, size: 22),
              const SizedBox(width: 10),
              const Text('Confirm Batch Rename', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Apply tags and rename ${_tracks.length} audio files using template:',
                style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.drive_file_rename_outline, size: 16, color: Theme.of(context).colorScheme.onPrimaryContainer),
                        const SizedBox(width: 6),
                        Text(
                          'ACTIVE TEMPLATE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      TaggerService.renameTemplate,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.outline)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    setState(() => _isSaving = true);

    // Download cover art once if a URL is set
    Uint8List? batchCoverBytes;
    if (_batchCoverUrl != null && _batchCoverUrl!.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse(_batchCoverUrl!));
        if (response.statusCode == 200) {
          batchCoverBytes = response.bodyBytes;
        }
      } catch (e) {
        debugPrint('Failed to fetch batch cover art: $e');
      }
    }

    final totalCount = _tracks.length;
    int savedCount = 0;
    int renamedCount = 0;
    int failedCount = 0;
    int processedCount = 0;

    // Show progress dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (processedCount == 0) {
              _runBatchSave(
                artist: artist,
                album: album,
                year: year,
                genre: genre,
                batchCoverBytes: batchCoverBytes,
                onProgress: (processed, saved, renamed, failed) {
                  if (!mounted) return;
                  setDialogState(() {
                    processedCount = processed;
                    savedCount = saved;
                    renamedCount = renamed;
                    failedCount = failed;
                  });
                  if (processed >= totalCount) {
                    Navigator.pop(ctx);
                  }
                },
              );
            }

            final progress = totalCount > 0 ? processedCount / totalCount : 0.0;

            return AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  CircularProgressIndicator(
                    value: progress > 0 ? progress : null,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Saving tags... $processedCount/$totalCount',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$savedCount saved',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  if (_alsoRenameFiles) ...[
                    const SizedBox(height: 4),
                    Text(
                      '$renamedCount files renamed',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                  if (failedCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '$failedCount failed',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress > 0 ? progress : null,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                      color: Theme.of(context).colorScheme.primary,
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _runBatchSave({
    required String artist,
    required String album,
    required String year,
    required String genre,
    required Uint8List? batchCoverBytes,
    required void Function(int processed, int saved, int renamed, int failed) onProgress,
  }) async {
    int processed = 0;
    int saved = 0;
    int renamed = 0;
    int failed = 0;

    for (var t in _tracks) {
      // Apply shared fields
      if (artist.isNotEmpty) t.artist = artist;
      if (album.isNotEmpty) t.album = album;
      if (year.isNotEmpty) t.year = year;
      if (genre.isNotEmpty) t.genre = genre;

      // Apply per-track title if edited
      final titleController = _titleControllers[t.id];
      if (titleController != null) {
        final newTitle = titleController.text.trim();
        if (newTitle.isNotEmpty) {
          t.title = newTitle;
        }
      }

      // Apply cover art
      if (_batchCoverUrl != null) {
        if (_batchCoverUrl!.isEmpty) {
          t.coverUrl = null;
          t.coverBytes = null;
          t.hasCover = false;
        } else {
          t.coverUrl = _batchCoverUrl;
          if (batchCoverBytes != null) {
            t.coverBytes = batchCoverBytes;
            t.hasCover = true;
          }
        }
      }

      final writeSuccess = await TaggerService.writeTags(t);
      if (writeSuccess) {
        saved++;
      } else {
        failed++;
      }

      if (_alsoRenameFiles) {
        final proposed = TaggerService.generateFilename(t);
        final res = await TaggerService.renameFile(t, proposed);
        if (res.success && !res.isAlreadyNamed) {
          renamed++;
        }
      }

      processed++;
      onProgress(processed, saved, renamed, failed);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _alsoRenameFiles
                    ? 'Saved tags ($renamed files renamed)${failed > 0 ? ", $failed failed" : ""}!'
                    : 'Saved tags${failed > 0 ? ", $failed failed" : ""}!',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Theme.of(context).colorScheme.onPrimaryContainer),
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)),
        ),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Batch Tag Editor'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('Multi-Edit', style: TextStyle(color: Theme.of(context).colorScheme.onSecondaryContainer, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Editing ${_tracks.length} Tracks Selected',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),

          // Selected Track Chips Carousel
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _tracks.map((t) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(t.displayTitle, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _titleControllers.remove(t.id)?.dispose();
                            _tracks.remove(t);
                            if (_tracks.isEmpty) Navigator.pop(context);
                          });
                        },
                        child: Icon(Icons.close, size: 14, color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Quick Action Buttons Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(Icons.format_list_numbered, size: 16, color: Theme.of(context).colorScheme.primary),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Auto-Number', style: TextStyle(fontSize: 12)),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: _autoNumberTracks,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(Icons.lyrics, size: 16, color: Theme.of(context).colorScheme.secondary),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Fetch Lyrics', style: TextStyle(fontSize: 12)),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.secondary,
                    side: BorderSide(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: _batchFetchLyrics,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shared Cover Art Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text('Update Cover for All Selected Tracks', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 12),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _batchCoverUrl != null && _batchCoverUrl!.isNotEmpty
                      ? Image.network(
                          _batchCoverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.photo, color: Theme.of(context).colorScheme.outline, size: 36),
                              const SizedBox(height: 4),
                              Text('Image Failed', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline)),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.photo, color: Theme.of(context).colorScheme.outline, size: 36),
                            const SizedBox(height: 4),
                            Text('Keep Original', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline)),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      icon: Icon(Icons.travel_explore, size: 14, color: Theme.of(context).colorScheme.secondary),
                      label: const Text('Search iTunes', style: TextStyle(fontSize: 11)),
                      onPressed: _openItunesSearchModal,
                    ),
                    const SizedBox(width: 8),
                    if (_batchCoverUrl != null)
                      OutlinedButton(
                        onPressed: () => setState(() => _batchCoverUrl = ''),
                        child: Text('Clear', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.error)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Shared Inputs
          TextField(
            controller: _artistController,
            decoration: const InputDecoration(
              labelText: 'ARTIST NAME (APPLIES TO ALL)',
              hintText: 'Leave blank to keep unchanged',
            ),
          ),
          const SizedBox(height: 10),

          TextField(
            controller: _albumController,
            decoration: const InputDecoration(
              labelText: 'ALBUM (APPLIES TO ALL)',
              hintText: 'Leave blank to keep unchanged',
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _yearController,
                  decoration: const InputDecoration(labelText: 'RELEASE YEAR'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _genreController,
                  decoration: const InputDecoration(labelText: 'GENRE'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Per-track title editing (expandable)
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.edit_note, color: Theme.of(context).colorScheme.primary, size: 22),
                  title: const Text('Per-Track Titles', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Edit individual song titles',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_tracks.length} tracks',
                          style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ),
                      Icon(_showPerTrackTitles ? Icons.expand_less : Icons.expand_more, color: Theme.of(context).colorScheme.outline),
                    ],
                  ),
                  onTap: () => setState(() => _showPerTrackTitles = !_showPerTrackTitles),
                ),
                if (_showPerTrackTitles)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: _tracks.asMap().entries.map((entry) {
                        final index = entry.key;
                        final t = entry.value;
                        final controller = _titleControllers[t.id]!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Track number badge
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    t.trackNo.isNotEmpty ? t.trackNo : '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Title text field
                              Expanded(
                                child: TextField(
                                  controller: controller,
                                  style: const TextStyle(fontSize: 13),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    hintText: t.displayTitle,
                                    hintStyle: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                                    ),
                                    suffixIcon: controller.text.isNotEmpty
                                        ? IconButton(
                                            icon: Icon(Icons.cancel, size: 14, color: Theme.of(context).colorScheme.outline),
                                            onPressed: () {
                                              controller.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Also rename files checkbox
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Row(
                children: [
                  Icon(Icons.drive_file_rename_outline, size: 18, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Auto-rename files with template', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              subtitle: Text(
                'Uses template: "${TaggerService.renameTemplate}"',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline),
              ),
              value: _alsoRenameFiles,
              onChanged: (val) => setState(() => _alsoRenameFiles = val),
            ),
          ),
          const SizedBox(height: 12),

          // Informational note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info, color: Theme.of(context).colorScheme.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Only filled fields will be applied. Empty fields keep each track\'s original value. Titles can be edited per-track above.',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2))),
        ),
        child: ElevatedButton.icon(
          icon: _isSaving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.done_all),
          label: Text(_isSaving ? 'Saving...' : 'Apply Changes to All Selected'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: _tracks.isEmpty || _isSaving ? null : _applyBatchTags,
        ),
      ),
    );
  }
}

class _BatchItunesSearchBottomSheet extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<ItunesMetadata> onSelect;

  const _BatchItunesSearchBottomSheet({required this.initialQuery, required this.onSelect});

  @override
  State<_BatchItunesSearchBottomSheet> createState() => _BatchItunesSearchBottomSheetState();
}

class _BatchItunesSearchBottomSheetState extends State<_BatchItunesSearchBottomSheet> {
  late TextEditingController _searchController;
  List<ItunesMetadata> _results = [];
  bool _isLoading = false;
  int _displayLimit = 10;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.isNotEmpty) _search();
  }

  Future<void> _search() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;

    setState(() {
      _isLoading = true;
      _displayLimit = 10;
    });
    final res = await ItunesService.search(q);
    setState(() {
      _results = res;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: SizedBox(
        height: 480,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Search iTunes Metadata', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search artist and/or album...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: _search,
                  child: const Text('Search'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _results.isEmpty
                      ? Center(child: Text('No results. Enter query above.', style: TextStyle(color: Theme.of(context).colorScheme.outline)))
                      : ListView.builder(
                          itemCount: _results.length > _displayLimit ? _displayLimit + 1 : _results.length,
                          itemBuilder: (ctx, idx) {
                            if (idx == _displayLimit) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12.0),
                                child: Center(
                                  child: TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _displayLimit += 15;
                                      });
                                    },
                                    icon: const Icon(Icons.expand_more),
                                    label: const Text('Show More'),
                                  ),
                                ),
                              );
                            }

                            final item = _results[idx];
                            return ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  item.thumbnailUrl,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Icon(
                                    Icons.image_not_supported,
                                    size: 20,
                                    color: Theme.of(context).colorScheme.outline,
                                  ),
                                ),
                              ),
                              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text('${item.artist} • ${item.album} (${item.year})', style: const TextStyle(fontSize: 11)),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                  foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                ),
                                onPressed: () => widget.onSelect(item),
                                child: const Text('Apply', style: TextStyle(fontSize: 11)),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
