import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/track.dart';
import '../models/online_metadata.dart';
import '../services/itunes_service.dart';
import '../services/jiosaavn_service.dart';
import '../services/lrclib_service.dart';
import '../services/simpmusic_service.dart';
import '../services/tagger_service.dart';

class SingleTagEditorScreen extends StatefulWidget {
  final Track track;

  const SingleTagEditorScreen({super.key, required this.track});

  @override
  State<SingleTagEditorScreen> createState() => _SingleTagEditorScreenState();
}

class _SingleTagEditorScreenState extends State<SingleTagEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late TextEditingController _albumController;
  late TextEditingController _yearController;
  late TextEditingController _genreController;
  late TextEditingController _trackNoController;
  late TextEditingController _lyricsController;

  bool _lyricsExpanded = false;
  bool _isFetchingLyrics = false;
  String _selectedLyricsProvider = 'Auto';
  String? _coverUrl;
  bool _coverRemoved = false;

  @override
  void initState() {
    super.initState();
    final t = widget.track;
    _titleController = TextEditingController(text: t.title.replaceAll('\u0000', '').trim());
    _artistController = TextEditingController(text: t.artist.replaceAll('\u0000', '').trim());
    _albumController = TextEditingController(text: t.album.replaceAll('\u0000', '').trim());
    _yearController = TextEditingController(text: t.year.replaceAll('\u0000', '').trim());
    _genreController = TextEditingController(text: t.genre.replaceAll('\u0000', '').trim());
    _trackNoController = TextEditingController(text: t.trackNo.replaceAll('\u0000', '').trim());
    _lyricsController = TextEditingController(text: t.lyrics.replaceAll('\u0000', '').trim());
    _coverUrl = t.coverUrl;
    _coverRemoved = false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _yearController.dispose();
    _genreController.dispose();
    _trackNoController.dispose();
    _lyricsController.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  Future<void> _saveTrack() async {
    setState(() => _isSaving = true);

    widget.track.title = _titleController.text.replaceAll('\u0000', '').trim();
    widget.track.artist = _artistController.text.replaceAll('\u0000', '').trim();
    widget.track.album = _albumController.text.replaceAll('\u0000', '').trim();
    widget.track.year = _yearController.text.replaceAll('\u0000', '').trim();
    widget.track.genre = _genreController.text.replaceAll('\u0000', '').trim();
    widget.track.trackNo = _trackNoController.text.replaceAll('\u0000', '').trim();
    widget.track.lyrics = _lyricsController.text.replaceAll('\u0000', '').trim();

    if (_coverUrl != null && _coverUrl!.isNotEmpty) {
      widget.track.coverUrl = _coverUrl;
      try {
        final response = await http.get(Uri.parse(_coverUrl!));
        if (response.statusCode == 200) {
          widget.track.coverBytes = response.bodyBytes;
          widget.track.hasCover = true;
        }
      } catch (e) {
        debugPrint('Failed to fetch cover art: $e');
      }
    } else if (_coverRemoved) {
      widget.track.coverUrl = null;
      widget.track.coverBytes = null;
      widget.track.hasCover = false;
    }

    final success = await TaggerService.writeTags(widget.track);

    if (mounted) {
      setState(() => _isSaving = false);
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Theme.of(context).colorScheme.onPrimary, size: 18),
                const SizedBox(width: 8),
                const Text('Tags saved successfully'),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to save tags to file.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        );
      }
    }
  }

  Future<void> _handleRenameFile(Track t, String proposedName) async {
    if (t.filename == proposedName) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('File is already named "$proposedName"')),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      return;
    }

    // Confirmation dialog before renaming
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.drive_file_rename_outline, color: Theme.of(context).colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            const Text('Confirm File Rename', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to rename this audio file on your device storage?',
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            // Material 3 Comparison Block with High Text Contrast & Visibility
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Current Filename Card (M3 surfaceContainerHighest)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.audio_file_outlined, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text(
                            'CURRENT FILENAME',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.filename,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
                    ),
                    child: Icon(
                      Icons.arrow_downward_rounded,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      size: 16,
                    ),
                  ),
                ),
                // 2. Proposed Filename Card (M3 primaryContainer)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.drive_file_rename_outline, size: 14, color: Theme.of(context).colorScheme.onPrimaryContainer),
                          const SizedBox(width: 6),
                          Text(
                            'NEW FILENAME',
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
                        proposedName,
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Rename', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await TaggerService.renameFile(t, proposedName);
    if (!mounted) return;

    if (result.success) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.message,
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
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.message,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.errorContainer,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          duration: const Duration(seconds: 5),
          action: result.message.toLowerCase().contains('permission')
              ? SnackBarAction(
                  label: 'Settings',
                  textColor: Theme.of(context).colorScheme.primary,
                  onPressed: () => openAppSettings(),
                )
              : null,
        ),
      );
    }
  }

  Future<void> _fetchLyrics({String? customArtist, String? customTitle}) async {
    final artist = (customArtist ?? _artistController.text).trim();
    final title = (customTitle ?? _titleController.text).trim();

    if (artist.isEmpty && title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an Artist and Song Title')),
      );
      return;
    }

    setState(() => _isFetchingLyrics = true);
    String? foundLyrics;
    String? source;

    if (_selectedLyricsProvider == 'LRCLIB' || _selectedLyricsProvider == 'Auto') {
      final res = await LrclibService.fetchLyrics(artist, title);
      if (res.found) {
        foundLyrics = res.syncedLyrics.isNotEmpty ? res.syncedLyrics : res.plainLyrics;
        source = 'LRCLIB';
      }
    }

    if (foundLyrics == null && (_selectedLyricsProvider == 'SimpMusic' || _selectedLyricsProvider == 'Auto')) {
      final res = await SimpMusicService.fetchLyrics(artist, title);
      if (res.found) {
        foundLyrics = res.syncedLyrics.isNotEmpty ? res.syncedLyrics : res.plainLyrics;
        source = 'SimpMusic';
      }
    }
    if (!mounted) return;
    setState(() => _isFetchingLyrics = false);
    if (foundLyrics != null && foundLyrics.isNotEmpty) {

      setState(() {
        _lyricsController.text = foundLyrics!;
        _lyricsExpanded = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lyrics fetched from $source!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No lyrics found on ${_selectedLyricsProvider == 'Auto' ? 'LRCLIB or SimpMusic' : _selectedLyricsProvider}. Tap 🔍 to try a custom search.')),
      );
    }
  }

  void _openLyricsSearchDialog() {
    final titleCtrl = TextEditingController(text: LrclibService.cleanString(_titleController.text));
    final artistCtrl = TextEditingController(text: LrclibService.cleanString(_artistController.text));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.search, size: 20),
            SizedBox(width: 8),
            Text('Search Lyrics', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter the clean song title and artist:',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Song Title',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: artistCtrl,
              decoration: const InputDecoration(
                labelText: 'Artist Name',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.search, size: 16),
            label: const Text('Search'),
            onPressed: () {
              Navigator.pop(ctx);
              _fetchLyrics(
                customArtist: artistCtrl.text.trim(),
                customTitle: titleCtrl.text.trim(),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openAutoFillModal() {
    String query = ('${_titleController.text} ${_artistController.text}').replaceAll('\u0000', '').trim();
    if (query.isEmpty) {
      query = widget.track.filePath
          .split(RegExp(r'[/\\]'))
          .last
          .replaceAll(RegExp(r'\.mp3$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[_\-\.]+'), ' ')
          .trim();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _MetadataSearchBottomSheet(
        initialQuery: query,
        onSelect: (item) {
          setState(() {
            _titleController.text = item.title.replaceAll('\u0000', '').trim();
            _artistController.text = item.artist.replaceAll('\u0000', '').trim();
            _albumController.text = item.album.replaceAll('\u0000', '').trim();
            _yearController.text = item.year.replaceAll('\u0000', '').trim();
            _genreController.text = item.genre.replaceAll('\u0000', '').trim();
            if (item.trackNo.isNotEmpty) _trackNoController.text = item.trackNo.replaceAll('\u0000', '').trim();
            if (item.artworkUrl.isNotEmpty) {
              _coverUrl = item.artworkUrl;
              _coverRemoved = false;
            }
          });
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Applied tags & artwork from ${item.source}!')),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.track;
    final renamePreview = TaggerService.generateFilename(t.copyWith(
      title: _titleController.text,
      artist: _artistController.text,
      album: _albumController.text,
      year: _yearController.text,
      trackNo: _trackNoController.text,
    ));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Edit Track'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Revert Changes',
            onPressed: () {
              setState(() {
                _titleController.text = t.title;
                _artistController.text = t.artist;
                _albumController.text = t.album;
                _yearController.text = t.year;
                _genreController.text = t.genre;
                _trackNoController.text = t.trackNo;
                _lyricsController.text = t.lyrics;
                _coverUrl = t.coverUrl;
                _coverRemoved = false;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: FilledButton.icon(
              icon: _isSaving 
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_rounded, size: 16),
              label: Text(_isSaving ? 'Saving...' : 'Save', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              onPressed: _isSaving ? null : _saveTrack,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // Sub-header path ribbon
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.audio_file_outlined, size: 14, color: Theme.of(context).colorScheme.outline),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t.filePath,
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline, fontFamily: 'monospace'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Clean Album Cover Card (No Ambient Glow)
          Center(
            child: Hero(
              tag: 'cover-${widget.track.filePath}',
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
                    width: 1.0,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.track.coverBytes != null && widget.track.coverBytes!.isNotEmpty && _coverUrl == null && !_coverRemoved
                    ? Image.memory(
                        widget.track.coverBytes!,
                        cacheWidth: 400,
                        cacheHeight: 400,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.music_note_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 64,
                        ),
                      )
                    : (_coverUrl != null && _coverUrl!.isNotEmpty && !_coverRemoved
                        ? Image.network(
                            _coverUrl!,
                            cacheWidth: 400,
                            cacheHeight: 400,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.music_note_rounded,
                              color: Theme.of(context).colorScheme.primary,
                              size: 64,
                            ),
                          )
                        : Icon(Icons.music_note_rounded, color: Theme.of(context).colorScheme.primary, size: 64)),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Cover Art Action (Remove if exists)
          if ((_coverUrl != null && _coverUrl!.isNotEmpty && !_coverRemoved) ||
              (widget.track.coverBytes != null && widget.track.coverBytes!.isNotEmpty && !_coverRemoved)) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                icon: Icon(Icons.delete_outline_rounded, size: 16, color: Theme.of(context).colorScheme.error),
                label: Text('Remove Cover Art', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.error)),
                onPressed: () => setState(() {
                  _coverUrl = null;
                  _coverRemoved = true;
                }),
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Auto-fill Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.auto_awesome_rounded, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Auto-Fill Metadata', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text('Search JioSaavn & iTunes for official tags & art', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  onPressed: _openAutoFillModal,
                  child: const Text('Auto-Fill', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 1: Track Information Grouped Card
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'TRACK INFORMATION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _buildGroupedTextField(
                  label: 'Title',
                  hintText: 'Track Title',
                  controller: _titleController,
                  icon: Icons.title_rounded,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 48,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.15),
                ),
                _buildGroupedTextField(
                  label: 'Artist',
                  hintText: 'Track Artist',
                  controller: _artistController,
                  icon: Icons.person_outline_rounded,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 48,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.15),
                ),
                _buildGroupedTextField(
                  label: 'Album',
                  hintText: 'Album Name',
                  controller: _albumController,
                  icon: Icons.album_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 2: Metadata Details Grouped Card
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'METADATA & DETAILS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _buildGroupedTextField(
                  label: 'Track Number',
                  hintText: 'e.g. 1',
                  controller: _trackNoController,
                  icon: Icons.format_list_numbered_rounded,
                  keyboardType: TextInputType.number,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 48,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.15),
                ),
                _buildGroupedTextField(
                  label: 'Release Year',
                  hintText: 'e.g. 2026',
                  controller: _yearController,
                  icon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.number,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 48,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.15),
                ),
                _buildGroupedTextField(
                  label: 'Genre',
                  hintText: 'e.g. Rock, Pop, Classical',
                  controller: _genreController,
                  icon: Icons.category_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Embedded Lyrics Accordion
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lyrics, color: Theme.of(context).colorScheme.secondary, size: 20),
                  title: const Text('Embedded Lyrics', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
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
                          _lyricsController.text.isNotEmpty ? 'Embedded' : 'None',
                          style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ),
                      Icon(_lyricsExpanded ? Icons.expand_less : Icons.expand_more, color: Theme.of(context).colorScheme.outline),
                    ],
                  ),
                  onTap: () => setState(() => _lyricsExpanded = !_lyricsExpanded),
                ),
                if (_lyricsExpanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            PopupMenuButton<String>(
                              initialValue: _selectedLyricsProvider,
                              tooltip: 'Select lyrics provider',
                              onSelected: (val) => setState(() => _selectedLyricsProvider = val),
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(
                                  value: 'Auto',
                                  child: Row(
                                    children: [
                                      Icon(Icons.auto_awesome, size: 16),
                                      SizedBox(width: 8),
                                      Text('Auto (LRCLIB + SimpMusic)', style: TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'SimpMusic',
                                  child: Row(
                                    children: [
                                      Icon(Icons.music_note, size: 16),
                                      SizedBox(width: 8),
                                      Text('SimpMusic API', style: TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'LRCLIB',
                                  child: Row(
                                    children: [
                                      Icon(Icons.lyrics, size: 16),
                                      SizedBox(width: 8),
                                      Text('LRCLIB Database', style: TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _selectedLyricsProvider == 'Auto' ? 'Provider: Auto' : 'Provider: $_selectedLyricsProvider',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  Icon(Icons.arrow_drop_down, size: 16, color: Theme.of(context).colorScheme.primary),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.search, size: 16),
                                  tooltip: 'Search Lyrics Manually',
                                  style: IconButton.styleFrom(
                                    padding: const EdgeInsets.all(6),
                                    minimumSize: const Size(28, 28),
                                  ),
                                  onPressed: _isFetchingLyrics ? null : _openLyricsSearchDialog,
                                ),
                                const SizedBox(width: 4),
                                ElevatedButton.icon(
                              icon: _isFetchingLyrics
                                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.sync, size: 14),
                                  label: Text(
                                    _selectedLyricsProvider == 'Auto' ? 'Fetch Lyrics' : 'Fetch $_selectedLyricsProvider',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                                foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              ),
                              onPressed: _isFetchingLyrics ? null : _fetchLyrics,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _lyricsController,
                          maxLines: 6,
                          style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                          decoration: InputDecoration(
                            hintText: 'Paste lyrics or tap Fetch LRCLIB...',
                            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                            filled: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // File Renaming Card (Material 3 Dynamic State & Colors)
          () {
            final isRenamed = t.filename == renamePreview;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isRenamed ? Theme.of(context).colorScheme.secondaryContainer : Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isRenamed ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.outlineVariant,
                  width: isRenamed ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isRenamed ? Icons.check_circle_rounded : Icons.drive_file_rename_outline,
                            color: isRenamed ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isRenamed ? 'File Renamed & In Sync' : 'Rename Audio File',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isRenamed ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        icon: Icon(
                          isRenamed ? Icons.done_all_rounded : Icons.drive_file_rename_outline,
                          size: 14,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isRenamed
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.primary,
                          foregroundColor: isRenamed
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        onPressed: () => _handleRenameFile(t, renamePreview),
                        label: Text(
                          isRenamed ? 'Renamed' : 'Rename',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isRenamed) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filename: ',
                          style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold),
                        ),
                        Expanded(
                          child: Text(
                            t.filename,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Matches the current template expression (%artist% - %title%)',
                      style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSecondaryContainer),
                    ),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current: ', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            t.filename,
                            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w500, fontFamily: 'monospace'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Proposed: ', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            renamePreview,
                            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildGroupedTextField({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                labelText: label,
                hintText: hintText,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              icon: Icon(
                Icons.cancel_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.6),
              ),
              onPressed: () {
                setState(() => controller.clear());
              },
            ),
        ],
      ),
    );
  }
}

// Unified Online Metadata Search Bottom Sheet
class _MetadataSearchBottomSheet extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<OnlineMetadata> onSelect;

  const _MetadataSearchBottomSheet({required this.initialQuery, required this.onSelect});

  @override
  State<_MetadataSearchBottomSheet> createState() => _MetadataSearchBottomSheetState();
}

class _MetadataSearchBottomSheetState extends State<_MetadataSearchBottomSheet> {
  late TextEditingController _searchController;
  List<OnlineMetadata> _results = [];
  bool _isLoading = false;
  int _displayLimit = 10;
  String _selectedSource = 'Auto'; // 'Auto', 'JioSaavn', 'iTunes'
  String? _fallbackNotice;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.isNotEmpty) _search();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;

    setState(() {
      _isLoading = true;
      _fallbackNotice = null;
      _displayLimit = 10;
    });

    List<OnlineMetadata> results = [];
    String? notice;

    try {
      if (_selectedSource == 'JioSaavn') {
        final jioRes = await JioSaavnService.search(q);
        results = jioRes.map((m) => OnlineMetadata.fromJioSaavn(m)).toList();
      } else if (_selectedSource == 'iTunes') {
        final itunesRes = await ItunesService.search(q);
        results = itunesRes.map((m) => OnlineMetadata.fromItunes(m)).toList();
      } else {
        // Auto mode: Default to JioSaavn, fallback to iTunes if no results
        final jioRes = await JioSaavnService.search(q);
        if (jioRes.isNotEmpty) {
          results = jioRes.map((m) => OnlineMetadata.fromJioSaavn(m)).toList();
        } else {
          final itunesRes = await ItunesService.search(q);
          if (itunesRes.isNotEmpty) {
            notice = 'No JioSaavn matches. Showing iTunes results.';
            results = itunesRes.map((m) => OnlineMetadata.fromItunes(m)).toList();
          }
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _results = results;
        _fallbackNotice = notice;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: SizedBox(
        height: 520,
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.auto_awesome_rounded, size: 18, color: theme.colorScheme.onPrimaryContainer),
                    ),
                    const SizedBox(width: 10),
                    const Text('Auto-Fill Metadata', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 10),

            // Search Bar
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search title and/or artist...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () {
                                setState(() => _searchController.clear());
                              },
                            )
                          : null,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: _search,
                  child: const Text('Search'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Source Selector Chips
            Row(
              children: [
                Text(
                  'Source: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(width: 6),
                _buildSourceChip('Auto', Icons.auto_mode_rounded),
                const SizedBox(width: 6),
                _buildSourceChip('JioSaavn', Icons.music_note_rounded),
                const SizedBox(width: 6),
                _buildSourceChip('iTunes', Icons.album_outlined),
              ],
            ),
            const SizedBox(height: 8),

            // Fallback Notice (if any)
            if (_fallbackNotice != null)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 14, color: theme.colorScheme.onTertiaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _fallbackNotice!,
                        style: TextStyle(fontSize: 11, color: theme.colorScheme.onTertiaryContainer, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),

            // Results List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _results.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off_rounded, size: 44, color: theme.colorScheme.outline.withValues(alpha: 0.6)),
                              const SizedBox(height: 8),
                              Text(
                                'No results found',
                                style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Try switching provider chips or adjusting the query',
                                style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
                              ),
                            ],
                          ),
                        )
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
                            final isJio = item.source == 'JioSaavn';

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  item.thumbnailUrl,
                                  cacheWidth: 120,
                                  cacheHeight: 120,
                                  width: 46,
                                  height: 46,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    width: 46,
                                    height: 46,
                                    color: theme.colorScheme.surfaceContainerHighest,
                                    child: Icon(
                                      Icons.music_note_rounded,
                                      size: 22,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.artist}${item.album.isNotEmpty ? " • ${item.album}" : ""}${item.year.isNotEmpty ? " (${item.year})" : ""}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: isJio
                                              ? (isDark ? Colors.teal.shade900 : Colors.teal.shade50)
                                              : (isDark ? Colors.blue.shade900 : Colors.blue.shade50),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.source,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: isJio ? Colors.teal : Colors.blue,
                                          ),
                                        ),
                                      ),
                                      if (item.genre.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            item.genre,
                                            style: TextStyle(fontSize: 10, color: theme.colorScheme.outline),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              trailing: FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  backgroundColor: theme.colorScheme.primaryContainer,
                                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => widget.onSelect(item),
                                child: const Text('Apply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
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

  Widget _buildSourceChip(String source, IconData icon) {
    final isSelected = _selectedSource == source;
    final theme = Theme.of(context);

    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 13,
        color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
      ),
      label: Text(source, style: const TextStyle(fontSize: 11)),
      selected: isSelected,
      selectedColor: theme.colorScheme.primary,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
      ),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      onSelected: (selected) {
        if (selected && _selectedSource != source) {
          setState(() {
            _selectedSource = source;
          });
          _search();
        }
      },
    );
  }
}


