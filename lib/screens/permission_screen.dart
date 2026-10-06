import 'dart:io';
import 'package:flutter/material.dart';
import '../models/track.dart';
import '../services/tagger_service.dart';
import 'library_screen.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _isLoading = false;
  String _statusText = '';

  Future<void> _handlePickFolder() async {
    setState(() {
      _isLoading = true;
      _statusText = 'Requesting storage permission...';
    });

    final folder = await TaggerService.pickMusicFolder();
    if (folder == null) {
      setState(() {
        _isLoading = false;
        _statusText = '';
      });
      return;
    }

    await _scanAndNavigate(folder);
  }

  Future<void> _handleDefaultFolder() async {
    setState(() {
      _isLoading = true;
      _statusText = 'Checking default Music directory...';
    });

    const defaultPath = '/storage/emulated/0/Music';
    await TaggerService.requestStoragePermission();

    if (Directory(defaultPath).existsSync()) {
      await _scanAndNavigate(defaultPath);
    } else {
      // If default path doesn't exist (e.g. on emulator/desktop), open picker
      final folder = await TaggerService.pickMusicFolder();
      if (folder != null) {
        await _scanAndNavigate(folder);
      } else {
        setState(() {
          _isLoading = false;
          _statusText = '';
        });
      }
    }
  }

  Future<void> _scanAndNavigate(String folderPath) async {
    setState(() {
      _statusText = 'Scanning for audio tracks in:\n$folderPath';
    });

    final tracks = await TaggerService.scanMusicFolder(folderPath);

    if (!mounted) return;

    if (tracks.isEmpty) {
      // Show dialog if no audio tracks found
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          title: Text('No Audio Files Found', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          content: Text(
            'No supported audio tracks (.mp3, .flac, .opus, .ogg, .m4a, .wav) were found in:\n$folderPath\n\nYou can pick another folder or load demo tracks.',
            style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _loadDemoTracks();
              },
              child: const Text('Load Demo Tracks'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _handlePickFolder();
              },
              child: const Text('Pick Another Folder'),
            ),
          ],
        ),
      );
      setState(() {
        _isLoading = false;
        _statusText = '';
      });
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LibraryScreen(tracks: tracks, folderPath: folderPath),
      ),
    );
  }

  void _loadDemoTracks() {
    final demoTracks = [
      Track(
        id: '1',
        filePath: '/storage/emulated/0/Music/01 - Midnight City.mp3',
        filename: '01 - Midnight City.mp3',
        title: 'Midnight City',
        artist: 'M83',
        album: "Hurry Up, We're Dreaming",
        year: '2011',
        genre: 'Synthwave / Electronic',
        trackNo: '1',
        hasCover: true,
        coverUrl: 'https://is1-ssl.mzstatic.com/image/thumb/Music115/v4/74/c7/24/74c7247d-8153-fba4-7e9c-5e921d234676/00602527838527.rgb.jpg/600x600bb.jpg',
        durationFormatted: '4:03',
        bitrate: 320,
        sizeMb: 9.4,
        lyrics: "[00:00.00] Waiting in a car\n[00:03.00] Waiting for a ride in the dark\n[00:07.50] The night city grows\n[00:11.00] Look and see her eyes, they glow",
      ),
      Track(
        id: '2',
        filePath: '/storage/emulated/0/Music/02 - Starboy.mp3',
        filename: '02 - Starboy.mp3',
        title: 'Starboy',
        artist: 'The Weeknd',
        album: 'Starboy',
        year: '2016',
        genre: 'R&B / Pop',
        trackNo: '2',
        hasCover: true,
        coverUrl: 'https://is1-ssl.mzstatic.com/image/thumb/Music125/v4/4a/79/7c/4a797c23-289b-8be2-7f28-10e39a3f2b18/16UMGIM60699.rgb.jpg/600x600bb.jpg',
        durationFormatted: '3:50',
        bitrate: 320,
        sizeMb: 8.8,
        lyrics: "I'm tryna put you in the worst mood, ah\nP1 cleaner than your church shoes, ah",
      ),
      Track(
        id: '3',
        filePath: '/storage/emulated/0/Music/track_03_needs_tags.mp3',
        filename: 'track_03_needs_tags.mp3',
        title: '',
        artist: '',
        album: '',
        year: '',
        genre: '',
        trackNo: '',
        hasCover: false,
        durationFormatted: '3:15',
        bitrate: 192,
        sizeMb: 4.5,
      ),
      Track(
        id: '4',
        filePath: '/storage/emulated/0/Music/04 - Blinding Lights.mp3',
        filename: '04 - Blinding Lights.mp3',
        title: 'Blinding Lights',
        artist: 'The Weeknd',
        album: 'After Hours',
        year: '2020',
        genre: 'Synthpop',
        trackNo: '9',
        hasCover: true,
        coverUrl: 'https://is1-ssl.mzstatic.com/image/thumb/Music115/v4/31/67/6f/31676f62-1d54-a636-6cf4-bf38435d8869/20UMGIM10185.rgb.jpg/600x600bb.jpg',
        durationFormatted: '3:20',
        bitrate: 320,
        sizeMb: 7.8,
      ),
    ];

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LibraryScreen(tracks: demoTracks, folderPath: 'Demo Library'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // Glowing Emblem
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
                            blurRadius: 40,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.folder_open,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        size: 54,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Title & Subtitle
              Text(
                'Select Music Folder',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'TuneTag needs permission to access and tag audio files stored on your device storage.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // Permission Features Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    _buildFeatureItem(
                      Icons.lock_outline,
                      '100% Offline & Private',
                      'No audio files leave your device. All tagging happens locally.',
                    ),
                    Divider(height: 20, color: Theme.of(context).colorScheme.outlineVariant),
                    _buildFeatureItem(
                      Icons.album,
                      'ID3 Tags & Cover Art',
                      'Safely updates titles, artists, albums, and embeds high-res covers.',
                    ),
                    Divider(height: 20, color: Theme.of(context).colorScheme.outlineVariant),
                    _buildFeatureItem(
                      Icons.folder_shared,
                      'Choose Your Folder',
                      'Pick any directory on your device or SD card to manage.',
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Loading Indicator / Actions
              if (_isLoading) ...[
                Column(
                  children: [
                    CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 14),
                    Text(
                      _statusText,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ] else ...[
                // Primary Button: Grant & Select Folder
                ElevatedButton.icon(
                  icon: const Icon(Icons.folder_special, size: 20),
                  label: const Text(
                    'Grant & Select Music Folder',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    elevation: 2,
                  ),
                  onPressed: _handlePickFolder,
                ),
                const SizedBox(height: 10),

                // Secondary Button: Use Default Music Folder
                OutlinedButton.icon(
                  icon: const Icon(Icons.library_music, size: 18),
                  label: const Text('Use Default Music Folder (/Music)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4)),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  onPressed: _handleDefaultFolder,
                ),
                const SizedBox(height: 6),

                // Demo Tracks Button
                TextButton(
                  onPressed: _loadDemoTracks,
                  child: Text(
                    'Or explore with Demo Tracks',
                    style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}


