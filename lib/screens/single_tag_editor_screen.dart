import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/track.dart';
import '../services/itunes_service.dart';
import '../services/lrclib_service.dart';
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
  String? _coverUrl;
  bool _coverRemoved = false;

  @override
  void initState() {
    super.initState();
    final t = widget.track;
    _titleController = TextEditingController(text: t.title);
    _artistController = TextEditingController(text: t.artist);
    _albumController = TextEditingController(text: t.album);
    _yearController = TextEditingController(text: t.year);
    _genreController = TextEditingController(text: t.genre);
    _trackNoController = TextEditingController(text: t.trackNo);
    _lyricsController = TextEditingController(text: t.lyrics);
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

    widget.track.title = _titleController.text.trim();
    widget.track.artist = _artistController.text.trim();
    widget.track.album = _albumController.text.trim();
    widget.track.year = _yearController.text.trim();
    widget.track.genre = _genreController.text.trim();
    widget.track.trackNo = _trackNoController.text.trim();
    widget.track.lyrics = _lyricsController.text.trim();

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

  Future<void> _fetchLyrics() async {
    final artist = _artistController.text.trim();
    final title = _titleController.text.trim();

    if (artist.isEmpty && title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an Artist and Song Title')),
      );
      return;
    }

    setState(() => _isFetchingLyrics = true);
    final res = await LrclibService.fetchLyrics(artist, title);
    if (!mounted) return;
    setState(() => _isFetchingLyrics = false);
    if (res.found) {
      final lyrics = res.syncedLyrics.isNotEmpty ? res.syncedLyrics : res.plainLyrics;
      setState(() {
        _lyricsController.text = lyrics;
        _lyricsExpanded = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lyrics fetched from LRCLIB!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No lyrics found on LRCLIB')),
      );
    }
  }

  void _openItunesSearchModal() {
    final query = ('${_titleController.text} ${_artistController.text}').trim();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _ItunesSearchBottomSheet(
        initialQuery: query,
        onSelect: (item) {
          setState(() {
            _titleController.text = item.title;
            _artistController.text = item.artist;
            _albumController.text = item.album;
            _yearController.text = item.year;
            _genreController.text = item.genre;
            if (item.trackNo.isNotEmpty) _trackNoController.text = item.trackNo;
            if (item.artworkUrl.isNotEmpty) {
              _coverUrl = item.artworkUrl;
              _coverRemoved = false;
            }
          });
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Applied iTunes metadata & cover art!')),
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
        title: const Text('Tag Editor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Revert',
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
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              icon: _isSaving 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check, size: 16),
              label: Text(_isSaving ? 'Saving...' : 'Save'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: _isSaving ? null : _saveTrack,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Sub-header path ribbon
          Text(
            t.filePath,
            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Glowing Cover Art Card
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: widget.track.coverBytes != null && widget.track.coverBytes!.isNotEmpty && _coverUrl == null && !_coverRemoved
                      ? Image.memory(
                          widget.track.coverBytes!,
                          cacheWidth: 400,
                          cacheHeight: 400,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.music_note,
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
                                Icons.music_note,
                                color: Theme.of(context).colorScheme.primary,
                                size: 64,
                              ),
                            )
                          : Icon(Icons.music_note, color: Theme.of(context).colorScheme.primary, size: 64)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Cover Art Action Pills
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: Icon(Icons.travel_explore, size: 16, color: Theme.of(context).colorScheme.secondary),
                label: Text('Search iTunes', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface)),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4)),
                ),
                onPressed: _openItunesSearchModal,
              ),
              const SizedBox(width: 8),
              if ((_coverUrl != null && _coverUrl!.isNotEmpty && !_coverRemoved) ||
                  (widget.track.coverBytes != null && widget.track.coverBytes!.isNotEmpty && !_coverRemoved))
                OutlinedButton.icon(
                  icon: Icon(Icons.delete_outline, size: 16, color: Theme.of(context).colorScheme.error),
                  label: Text('Remove', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.error)),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    side: BorderSide(color: Theme.of(context).colorScheme.error.withValues(alpha: 0.3)),
                  ),
                  onPressed: () => setState(() {
                    _coverUrl = null;
                    _coverRemoved = true;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Auto-fill Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Auto-Fill Metadata', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      Text('Query iTunes official database', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                  onPressed: _openItunesSearchModal,
                  child: const Text('Auto-Fill', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Form Fields
          _buildTextField('SONG TITLE', _titleController),
          const SizedBox(height: 10),
          _buildTextField('ARTIST NAME', _artistController),
          const SizedBox(height: 10),
          _buildTextField('ALBUM', _albumController),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(child: _buildTextField('TRACK NO.', _trackNoController)),
              const SizedBox(width: 10),
              Expanded(child: _buildTextField('RELEASE YEAR', _yearController)),
            ],
          ),
          const SizedBox(height: 10),
          _buildTextField('GENRE', _genreController),
          const SizedBox(height: 16),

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
                            Text('Sync with LRCLIB database:', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            ElevatedButton.icon(
                              icon: _isFetchingLyrics
                                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.sync, size: 14),
                              label: const Text('Fetch LRCLIB', style: TextStyle(fontSize: 11)),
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

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          icon: Icon(Icons.cancel, size: 16, color: Theme.of(context).colorScheme.outline),
          onPressed: () => controller.clear(),
        ),
      ),
    );
  }
}

// iTunes Search Bottom Sheet
class _ItunesSearchBottomSheet extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<ItunesMetadata> onSelect;

  const _ItunesSearchBottomSheet({required this.initialQuery, required this.onSelect});

  @override
  State<_ItunesSearchBottomSheet> createState() => _ItunesSearchBottomSheetState();
}

class _ItunesSearchBottomSheetState extends State<_ItunesSearchBottomSheet> {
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
                      hintText: 'Search title and/or artist...',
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
                                  cacheWidth: 120,
                                  cacheHeight: 120,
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


