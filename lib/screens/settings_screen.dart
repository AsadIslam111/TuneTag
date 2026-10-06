import 'package:flutter/material.dart';
import '../services/tagger_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _selectedTheme;
  bool _dynamicColor = true;
  late TextEditingController _templateController;

  @override
  void initState() {
    super.initState();
    _templateController = TextEditingController(text: TaggerService.renameTemplate);
    // Read current theme from the global notifier so the button reflects reality
    _selectedTheme = AppTheme.themeModeToKey(AppTheme.themeNotifier.value);
  }

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  void _insertToken(String token) {
    final text = _templateController.text;
    final prefix = text.isNotEmpty && !text.endsWith(' ') ? ' ' : '';
    setState(() {
      _templateController.text = '$text$prefix$token';
    });
  }

  String _getSimulatedPreview() {
    final pattern = _templateController.text;
    final result = pattern
        .replaceAll('%artist%', 'M83')
        .replaceAll('%title%', 'Midnight City')
        .replaceAll('%album%', 'Hurry Up')
        .replaceAll('%year%', '2011')
        .replaceAll('%track%', '01');
    return '$result.<ext>';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Category 1: Appearance & Theme
          Row(
            children: [
              Icon(Icons.palette, color: Theme.of(context).colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Text('APPEARANCE & THEME', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme Mode', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildThemeButton('light', Icons.light_mode, 'Light'),
                    const SizedBox(width: 8),
                    _buildThemeButton('dark', Icons.dark_mode, 'Dark'),
                    const SizedBox(width: 8),
                    _buildThemeButton('system', Icons.brightness_auto, 'System'),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Dynamic Color', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('Harmonize UI colors with wallpaper', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                    Switch(
                      value: _dynamicColor,
                      activeThumbColor: Theme.of(context).colorScheme.primary,
                      onChanged: (val) => setState(() => _dynamicColor = val),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Category 2: Renaming & Filename Template
          Row(
            children: [
              Icon(Icons.drive_file_rename_outline, color: Theme.of(context).colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Text('RENAMING & FILENAME TEMPLATE', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _templateController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'TEMPLATE EXPRESSION',
                    suffixIcon: IconButton(
                      icon: Icon(Icons.cancel, size: 16, color: Theme.of(context).colorScheme.outline),
                      onPressed: () {
                        _templateController.clear();
                        setState(() {});
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Text('Available Tokens:', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildTokenChip('%artist%'),
                    _buildTokenChip('%title%'),
                    _buildTokenChip('%album%'),
                    _buildTokenChip('%track%'),
                    _buildTokenChip('%year%'),
                  ],
                ),
                const SizedBox(height: 14),

                // Simulated Preview Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SIMULATED OUTPUT:', style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.outline, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        _getSimulatedPreview(),
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                TextButton.icon(
                  icon: const Icon(Icons.restart_alt, size: 14),
                  label: const Text('Reset to standard (%artist% - %title%)', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    setState(() {
                      _templateController.text = '%artist% - %title%';
                      TaggerService.renameTemplate = '%artist% - %title%';
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Save Settings Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            onPressed: () async {
              final newTemplate = _templateController.text.trim();
              await TaggerService.saveRenameTemplate(newTemplate);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved successfully')),
              );
              Navigator.pop(context);
            },
            child: const Text('Save Settings', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeButton(String themeKey, IconData icon, String label) {
    final isSelected = _selectedTheme == themeKey;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedTheme = themeKey);
          AppTheme.setThemeMode(AppTheme.keyToThemeMode(themeKey));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isSelected ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTokenChip(String token) {
    return ActionChip(
      label: Text(token, style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: Theme.of(context).colorScheme.primary)),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: () => _insertToken(token),
    );
  }
}


