import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 頂部標題列：頭像（進入「我」頁）、標題、副標題、深/淺色切換。
/// 對應現有 web demo 嘅 `.app-header` / `.ab-row`。
class AppHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onAvatarTap;
  final VoidCallback onThemeToggle;
  final bool isDark;
  final bool showBack;
  final VoidCallback? onBack;

  const AppHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onAvatarTap,
    required this.onThemeToggle,
    required this.isDark,
    this.showBack = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s5, AppSpace.s4, AppSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _RoundIconButton(
            onTap: showBack ? onBack ?? onAvatarTap : onAvatarTap,
            bg: c.accentSoft,
            child: showBack
                ? Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: c.accent)
                : Icon(Icons.person_rounded, size: 22, color: c.accent),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: c.text,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: c.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          _RoundIconButton(
            onTap: onThemeToggle,
            bg: c.surfaceSolid,
            border: c.border,
            child: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.wb_sunny_rounded,
              size: 18,
              color: c.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Color bg;
  final Color? border;
  final Widget child;
  const _RoundIconButton({required this.onTap, required this.bg, required this.child, this.border});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: border != null ? Border.all(color: border!) : null,
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}
