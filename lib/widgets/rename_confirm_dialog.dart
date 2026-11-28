import 'package:flutter/material.dart';

/// Shows a VS Code file-compare style diff dialog for confirming a file rename.
/// Previous filename is highlighted in red (-), and proposed filename in green (+).
Future<bool?> showRenameConfirmDialog(
  BuildContext context, {
  required String currentName,
  required String proposedName,
}) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  // High-contrast WCAG-compliant diff colors for Light & Dark themes
  final oldBg = isDark ? const Color(0xFF3A181A) : const Color(0xFFFFEBEE);
  final oldBorder = isDark
      ? const Color(0xFFF48771).withValues(alpha: 0.45)
      : const Color(0xFFC62828).withValues(alpha: 0.35);
  final oldLabelColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB71C1C);
  final oldTextColor = isDark ? const Color(0xFFFECACA) : const Color(0xFF7F1D1D);

  final newBg = isDark ? const Color(0xFF143322) : const Color(0xFFE8F5E9);
  final newBorder = isDark
      ? const Color(0xFF4ADE80).withValues(alpha: 0.50)
      : const Color(0xFF2E7D32).withValues(alpha: 0.40);
  final newLabelColor = isDark ? const Color(0xFF86EFAC) : const Color(0xFF1B5E20);
  final newTextColor = isDark ? const Color(0xFFDCFCE7) : const Color(0xFF14532D);

  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(Icons.compare_arrows_rounded, color: theme.colorScheme.primary, size: 22),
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
            'Review the filename change before renaming on device storage:',
            style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),

          // Previous Filename (Red diff block)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: oldBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: oldBorder, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: oldLabelColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '-',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: oldLabelColor,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'PREVIOUS FILENAME',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: oldLabelColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  currentName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: oldTextColor,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Icon(
                Icons.arrow_downward_rounded,
                color: theme.colorScheme.onSurfaceVariant,
                size: 18,
              ),
            ),
          ),

          // New Filename (Green diff block)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: newBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: newBorder, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: newLabelColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '+',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: newLabelColor,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'NEW FILENAME',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: newLabelColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  proposedName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: newTextColor,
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
          child: Text('Cancel', style: TextStyle(color: theme.colorScheme.outline)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Confirm Rename', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}
