import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum BadgeTone { success, warning, danger, info, neutral }

/// Accessible pill combining icon, color, and text so status never relies on color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    this.tone = BadgeTone.neutral,
    this.semanticLabel,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final _BadgePalette palette = _paletteFor(tone, isDark);

    return Semantics(
      label: semanticLabel ?? label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 1,
        ),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.foreground.withAlpha(64)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: palette.foreground),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: palette.foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _BadgePalette _paletteFor(BadgeTone value, bool isDark) {
    switch (value) {
      case BadgeTone.success:
        return _BadgePalette(
          foreground: isDark ? const Color(0xFF86EFAC) : AppColors.success,
          background:
              isDark ? AppColors.successBgDark : AppColors.successBgLight,
        );
      case BadgeTone.warning:
        return _BadgePalette(
          foreground: isDark ? const Color(0xFFFCD34D) : AppColors.warning,
          background:
              isDark ? AppColors.warningBgDark : AppColors.warningBgLight,
        );
      case BadgeTone.danger:
        return _BadgePalette(
          foreground: isDark ? const Color(0xFFFCA5A5) : AppColors.danger,
          background:
              isDark ? AppColors.dangerBgDark : AppColors.dangerBgLight,
        );
      case BadgeTone.info:
        return _BadgePalette(
          foreground: isDark ? const Color(0xFF93C5FD) : AppColors.info,
          background: isDark ? AppColors.infoBgDark : AppColors.infoBgLight,
        );
      case BadgeTone.neutral:
        return _BadgePalette(
          foreground:
              isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
          background: isDark
              ? AppColors.darkBorder.withAlpha(128)
              : AppColors.lightBorder.withAlpha(128),
        );
    }
  }
}

class _BadgePalette {
  const _BadgePalette({required this.foreground, required this.background});

  final Color foreground;
  final Color background;
}
