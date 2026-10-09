import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/track.dart';
import '../services/tagger_service.dart';
import 'single_tag_editor_screen.dart';
import 'settings_screen.dart';

class LibraryScreen extends StatefulWidget {
  final List<Track> tracks;
  final String? folderPath;

  const LibraryScreen({super.key, required this.tracks, this.folderPath});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late List<Track> _tracks;
  String? _currentFolder;
  String _activeTab = 'tracks';
  String _searchQuery = '';
  bool _filterMissing = false;
  bool _filterOrganized = false;
  String _sortOrder = 'title';
  bool _isSelectMode = false;
  bool _isScanning = false;
  final Set<String> _selectedIds = {};
  bool _showSearchBar = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  int _totalTracks = 0;
  int _uniqueAlbums = 0;
  int _uniqueArtists = 0;
  int _missingTagsCount = 0;

  List<Track>? _cachedFilteredTracks;

  void _invalidateFilteredTracks() {
    _cachedFilteredTracks = null;
  }

  void _updateLibraryStats() {
    _invalidateFilteredTracks();
    _totalTracks = _tracks.length;
    _uniqueAlbums = _tracks.map((t) => t.album).where((a) => a.isNotEmpty).toSet().length;
    _uniqueArtists = _tracks.map((t) => t.artist).where((a) => a.isNotEmpty).toSet().length;
    _missingTagsCount = _tracks.where((t) => !t.isOrganized).length;
  }

  @override
  void initState() {
    super.initState();
    _tracks = List.from(widget.tracks);
    _currentFolder = widget.folderPath;
    _updateLibraryStats();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<Track> get _filteredTracks {
    if (_cachedFilteredTracks != null) return _cachedFilteredTracks!;

    var list = List<Track>.from(_tracks);

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((t) =>
        t.displayTitle.toLowerCase().contains(q) ||
        t.displayArtist.toLowerCase().contains(q) ||
        t.displayAlbum.toLowerCase().contains(q) ||
        t.filename.toLowerCase().contains(q)
      ).toList();
    }

    if (_filterMissing) {
      list = list.where((t) => !t.isOrganized).toList();
    }

    if (_filterOrganized) {
      list = list.where((t) => t.isOrganized).toList();
    }

    list.sort((a, b) {
      if (_sortOrder == 'title') return a.displayTitle.compareTo(b.displayTitle);
      if (_sortOrder == 'artist') return a.displayArtist.compareTo(b.displayArtist);
      if (_sortOrder == 'year') return b.year.compareTo(a.year);
      if (_sortOrder == 'filename') return a.filename.compareTo(b.filename);
      return 0;
    });

    _cachedFilteredTracks = list;
    return list;
  }

  Future<void> _changeFolder() async {
    final folder = await TaggerService.pickMusicFolder();
    if (!mounted) return;
    if (folder != null) {
      setState(() {
        _isScanning = true;
        _currentFolder = folder;
      });
      final tracks = await TaggerService.scanMusicFolder(folder);
      if (!mounted) return;
      setState(() {
        _tracks = tracks;
        _isScanning = false;
        _updateLibraryStats();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Loaded ${tracks.length} tracks from $folder')),
      );
    }
  }

  Future<void> _rescanFolder() async {
    if (_currentFolder == null) return;
    setState(() => _isScanning = true);
    final tracks = await TaggerService.scanMusicFolder(_currentFolder!);
    if (!mounted) return;
    setState(() {
      _tracks = tracks;
      _isScanning = false;
      _updateLibraryStats();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Rescanned ${_tracks.length} tracks')),
    );
  }

  void _toggleSelectTrack(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _quickRenameTrack(Track track) async {
    final proposedName = TaggerService.generateFilename(track);

    if (track.filename == proposedName) {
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.drive_file_rename_outline, color: Theme.of(context).colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Confirm File Rename',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rename this audio file on your storage using the active template?',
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
                        track.filename,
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

    final result = await TaggerService.renameFile(track, proposedName);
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
              Expanded(child: Text(result.message)),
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

  Future<void> _batchRenameSelectedTracks() async {
    final selectedTracks = _tracks.where((t) => _selectedIds.contains(t.id)).toList();
    if (selectedTracks.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.drive_file_rename_outline, color: Theme.of(context).colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Batch Rename Files',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rename all ${selectedTracks.length} selected files using template:',
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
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
                  const SizedBox(height: 4),
                  Text(
                    'Files matching the template will remain untouched.',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onPrimaryContainer),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Batch Rename', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    int successCount = 0;
    int alreadyNamedCount = 0;

    for (final track in selectedTracks) {
      final proposed = TaggerService.generateFilename(track);
      final res = await TaggerService.renameFile(track, proposed);
      if (res.success) {
        if (res.isAlreadyNamed) {
          alreadyNamedCount++;
        } else {
          successCount++;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _isSelectMode = false;
      _selectedIds.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Batch rename complete: $successCount renamed, $alreadyNamedCount already in sync.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onPrimaryContainer),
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
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTracks;
    final totalTracks = _totalTracks;
    final uniqueAlbums = _uniqueAlbums;
    final uniqueArtists = _uniqueArtists;
    final missingTagsCount = _missingTagsCount;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                image: const DecorationImage(
                  image: AssetImage('assets/images/logo.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TuneTag', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                Text('$totalTracks Tracks', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_showSearchBar ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _showSearchBar = !_showSearchBar;
                if (!_showSearchBar) {
                  _searchController.clear();
                  _searchQuery = '';
                  _invalidateFilteredTracks();
                  _searchFocusNode.unfocus();
                } else {
                  // Automatically request focus and pop up the keyboard
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _showSearchBar) {
                      FocusScope.of(context).requestFocus(_searchFocusNode);
                    }
                  });
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Collapsible Search Input
          if (_showSearchBar)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                onChanged: (val) => setState(() {
                  _searchQuery = val.trim();
                  _invalidateFilteredTracks();
                }),
                decoration: InputDecoration(
                  hintText: 'Search title, artist, album...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _invalidateFilteredTracks();
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
              ),
            ),

          // Category Chips Bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildCategoryChip('tracks', Icons.music_note, 'Tracks', totalTracks),
                const SizedBox(width: 8),
                _buildCategoryChip('albums', Icons.album, 'Albums', uniqueAlbums),
                const SizedBox(width: 8),
                _buildCategoryChip('artists', Icons.person, 'Artists', uniqueArtists),
                const SizedBox(width: 8),
                _buildCategoryChip('folders', Icons.folder, 'Folders', 1),
              ],
            ),
          ),

          // Storage Directory Card (Material 3 Secondary Container Style)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Icon(Icons.folder_special_rounded, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4ADE80),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'MUSIC FOLDER DIRECTORY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _currentFolder ?? 'Default Device Music',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _changeFolder,
                  icon: const Icon(Icons.drive_file_move_outlined, size: 14),
                  label: const Text('Change', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  tooltip: 'Rescan folder',
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: _isScanning
                      ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary))
                      : const Icon(Icons.autorenew, size: 18),
                  onPressed: _isScanning ? null : _rescanFolder,
                ),
              ],
            ),
          ),

          // Filter, Sort, and Multi-Select Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        // Sort Dropdown
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: DropdownButton<String>(
                            value: _sortOrder,
                            underline: const SizedBox(),
                            dropdownColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                            icon: Icon(Icons.expand_more, size: 16, color: Theme.of(context).colorScheme.outline),
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12),
                            items: const [
                              DropdownMenuItem(value: 'title', child: Text('Title (A-Z)')),
                              DropdownMenuItem(value: 'artist', child: Text('Artist (A-Z)')),
                              DropdownMenuItem(value: 'year', child: Text('Year')),
                              DropdownMenuItem(value: 'filename', child: Text('Filename')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _sortOrder = val;
                                  _invalidateFilteredTracks();
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Missing Tags Filter
                        FilterChip(
                          showCheckmark: false,
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Missing Tags', style: TextStyle(fontSize: 11)),
                              if (missingTagsCount > 0) ...[
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.error,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$missingTagsCount',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onError,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          avatar: Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: _filterMissing
                                ? Theme.of(context).colorScheme.onErrorContainer
                                : Theme.of(context).colorScheme.error,
                          ),
                          selected: _filterMissing,
                          selectedColor: Theme.of(context).colorScheme.errorContainer,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                          onSelected: (val) {
                            setState(() {
                              _filterMissing = val;
                              if (val) _filterOrganized = false;
                              _invalidateFilteredTracks();
                            });
                          },
                        ),
                        const SizedBox(width: 6),

                        // Organized Filter
                        FilterChip(
                          showCheckmark: false,
                          label: const Text('Organized', style: TextStyle(fontSize: 11)),
                          avatar: Icon(Icons.verified, size: 14, color: Theme.of(context).colorScheme.primary),
                          selected: _filterOrganized,
                          selectedColor: Theme.of(context).colorScheme.primaryContainer,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                          onSelected: (val) {
                            setState(() {
                              _filterOrganized = val;
                              if (val) _filterMissing = false;
                              _invalidateFilteredTracks();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),

                // Multi-select mode toggle button
                IconButton(
                  icon: Icon(_isSelectMode ? Icons.close : Icons.checklist, size: 20),
                  color: _isSelectMode ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline,
                  tooltip: _isSelectMode ? 'Cancel Selection' : 'Select Tracks',
                  onPressed: () {
                    setState(() {
                      _isSelectMode = !_isSelectMode;
                      if (!_isSelectMode) _selectedIds.clear();
                    });
                  },
                ),
              ],
            ),
          ),

          // Selection Context Bar (Material 3 Multi-Select Toolbar)
          if (_isSelectMode)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_selectedIds.length}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Tracks Selected',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () {
                          setState(() {
                            if (_selectedIds.length == _tracks.length) {
                              _selectedIds.clear();
                            } else {
                              _selectedIds.addAll(_tracks.map((t) => t.id));
                            }
                          });
                        },
                        child: Text(
                          _selectedIds.length == _tracks.length ? 'Deselect All' : 'Select All',
                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.drive_file_rename_outline, size: 14),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Batch Rename', style: TextStyle(fontSize: 12)),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.primary,
                            side: BorderSide(color: Theme.of(context).colorScheme.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: _selectedIds.isEmpty ? null : _batchRenameSelectedTracks,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Track List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text('No tracks found', style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    cacheExtent: 350,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final track = filtered[index];
                      final isSelected = _selectedIds.contains(track.id);

                      Widget coverWidget;
                      if (track.coverBytes != null && track.coverBytes!.isNotEmpty) {
                        coverWidget = Image.memory(
                          track.coverBytes!,
                          cacheWidth: 128,
                          cacheHeight: 128,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.music_note,
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                        );
                      } else if (track.coverUrl != null && track.coverUrl!.isNotEmpty) {
                        coverWidget = Image.network(
                          track.coverUrl!,
                          cacheWidth: 128,
                          cacheHeight: 128,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.music_note,
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                        );
                      } else {
                        coverWidget = Icon(Icons.music_note, color: Theme.of(context).colorScheme.primary, size: 24);
                      }

                      final missingList = track.missingFields;
                      final missingCount = missingList.length;
                      final isOrganized = missingCount == 0;

                      return RepaintBoundary(
                        key: ValueKey(track.id),
                        child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).colorScheme.surfaceContainerHigh
                              : Theme.of(context).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.25),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              if (_isSelectMode) {
                                _toggleSelectTrack(track.id);
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SingleTagEditorScreen(track: track),
                                  ),
                                ).then((_) {
                                  if (mounted) {
                                    setState(() => _updateLibraryStats());
                                  }
                                });
                              }
                            },
                            onLongPress: () {
                              if (!_isSelectMode) {
                                setState(() {
                                  _isSelectMode = true;
                                  _selectedIds.add(track.id);
                                });
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // Select mode checkbox
                                      if (_isSelectMode) ...[
                                        Padding(
                                          padding: const EdgeInsets.only(right: 8),
                                          child: Icon(
                                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                            color: isSelected
                                                ? Theme.of(context).colorScheme.primary
                                                : Theme.of(context).colorScheme.outline,
                                            size: 20,
                                          ),
                                        ),
                                      ],

                                      // Album Cover Thumbnail
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.surfaceContainer,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: coverWidget,
                                      ),
                                      const SizedBox(width: 10),

                                      // Expanded Track Title, Artist, Album & Tech Specs
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              track.displayTitle,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                height: 1.25,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${track.displayArtist} • ${track.displayAlbum}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    track.format,
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.bold,
                                                      color: Theme.of(context).colorScheme.primary,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    '${track.bitrate} kbps • ${track.durationFormatted}',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      color: Theme.of(context).colorScheme.outline,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Compact 3-Dot Menu Button only (No redundant edit button wasting width!)
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                        icon: Icon(
                                          Icons.more_vert,
                                          size: 20,
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                        color: Theme.of(context).colorScheme.surfaceContainerHigh,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        onSelected: (val) {
                                          if (val == 'rename') {
                                            _quickRenameTrack(track);
                                          } else if (val == 'edit') {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => SingleTagEditorScreen(track: track),
                                              ),
                                            ).then((_) {
                                              if (mounted) {
                                                setState(() => _updateLibraryStats());
                                              }
                                            });
                                          }
                                        },
                                        itemBuilder: (ctx) => [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(Icons.tune, size: 16, color: Theme.of(context).colorScheme.secondary),
                                                const SizedBox(width: 8),
                                                const Text('Edit Tags', style: TextStyle(fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'rename',
                                            child: Row(
                                              children: [
                                                Icon(Icons.drive_file_rename_outline, size: 16, color: Theme.of(context).colorScheme.primary),
                                                const SizedBox(width: 8),
                                                const Text('Rename File', style: TextStyle(fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),

                                  // Bottom Metadata Status Capsule: Taken to the bottom of the card so it never squishes title
                                  if (!isOrganized) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.3),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            size: 14,
                                            color: Theme.of(context).colorScheme.error,
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Theme.of(context).colorScheme.error,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              '$missingCount missing',
                                              style: TextStyle(
                                                color: Theme.of(context).colorScheme.onError,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              missingList.join(', '),
                                              style: TextStyle(
                                                color: Theme.of(context).colorScheme.error,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String tabKey, IconData icon, String label, int count) {
    final isActive = _activeTab == tabKey;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = tabKey),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer.withValues(alpha: 0.2) : Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


