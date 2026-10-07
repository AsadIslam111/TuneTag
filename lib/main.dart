import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'services/tagger_service.dart';
import 'screens/permission_screen.dart';
import 'screens/library_screen.dart';
import 'models/track.dart';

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
    final stopwatch = Stopwatch()..start();

    // Check if user has previously selected a music directory
    final savedFolder = await TaggerService.getSavedMusicFolder();

    List<Track> tracks = [];
    if (savedFolder != null) {
      tracks = await TaggerService.scanMusicFolder(savedFolder);
    }

    // Allow the smooth loading animation to complete at least one cycle (~1.8s)
    final elapsed = stopwatch.elapsedMilliseconds;
    if (elapsed < 1800) {
      await Future.delayed(Duration(milliseconds: 1800 - elapsed));
    }

    if (!mounted) return;

    if (savedFolder != null && tracks.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => LibraryScreen(tracks: tracks, folderPath: savedFolder),
          transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
      return;
    }

    // Otherwise direct user to Permission & Folder Selection Screen
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const PermissionScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1523),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/loading_animation.gif',
              width: 190,
              height: 190,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            const Text(
              'TuneTag',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Loading music library...',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.65),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

