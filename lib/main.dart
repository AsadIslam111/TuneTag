import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'services/tagger_service.dart';
import 'screens/permission_screen.dart';
import 'screens/library_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TaggerService.loadRenameTemplate();
  await AppTheme.loadThemePreference();
  runApp(const MP3TaggerApp());
}

class MP3TaggerApp extends StatelessWidget {
  const MP3TaggerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ValueListenableBuilder rebuilds MaterialApp when theme changes
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeNotifier,
      builder: (_, themeMode, __) {
        return MaterialApp(
          title: 'TuneTag',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const AppStartupScreen(),
        );
      },
    );
  }
}

class AppStartupScreen extends StatefulWidget {
  const AppStartupScreen({super.key});

  @override
  State<AppStartupScreen> createState() => _AppStartupScreenState();
}

class _AppStartupScreenState extends State<AppStartupScreen> {
  @override
  void initState() {
    super.initState();
    _checkSavedFolder();
  }

  Future<void> _checkSavedFolder() async {
    // Check if the user has previously selected a music directory
    final savedFolder = await TaggerService.getSavedMusicFolder();

    if (!mounted) return;

    if (savedFolder != null) {
      final tracks = await TaggerService.scanMusicFolder(savedFolder);
      if (tracks.isNotEmpty && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LibraryScreen(tracks: tracks, folderPath: savedFolder),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    // Otherwise, direct user to Permission & Folder Selection Screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const PermissionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'TuneTag',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
