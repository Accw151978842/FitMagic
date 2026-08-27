import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_bubble.dart';
import 'tryon_screen.dart';
import 'wardrobe_screen.dart';
import 'shop_screen.dart';
import 'diary_screen.dart';
import 'profile_screen.dart';

/// App 外殼：底部 4-tab 導覽 + 全域湯圓懸浮球。
/// 對應現有 web demo `#tabbar` + `.page` 結構。
class ShellScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onThemeToggle;
  const ShellScreen({super.key, required this.isDark, required this.onThemeToggle});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;
  AppState? _listening;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = context.read<AppState>();
    if (_listening != s) {
      _listening?.removeListener(_onStateChanged);
      _listening = s..addListener(_onStateChanged);
    }
  }

  void _onStateChanged() {
    final s = _listening;
    if (s == null) return;
    final req = s.requestedTab;
    if (req != null && req != _index) {
      s.clearTabRequest();
      setState(() => _index = req);
    } else if (req != null) {
      s.clearTabRequest();
    }
  }

  @override
  void dispose() {
    _listening?.removeListener(_onStateChanged);
    super.dispose();
  }

  static const _tabs = [
    _TabDef('試裝', Icons.accessibility_new_rounded),
    _TabDef('衣櫃', Icons.checkroom_rounded),
    _TabDef('商城', Icons.shopping_bag_rounded),
    _TabDef('日記', Icons.calendar_month_rounded),
  ];

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(isDark: widget.isDark, onThemeToggle: widget.onThemeToggle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pages = [
      TryOnScreen(onAvatarTap: _openProfile, isDark: widget.isDark, onThemeToggle: widget.onThemeToggle),
      WardrobeScreen(onAvatarTap: _openProfile, isDark: widget.isDark, onThemeToggle: widget.onThemeToggle),
      ShopScreen(onAvatarTap: _openProfile, isDark: widget.isDark, onThemeToggle: widget.onThemeToggle),
      DiaryScreen(onAvatarTap: _openProfile, isDark: widget.isDark, onThemeToggle: widget.onThemeToggle),
    ];

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: c.bgGradient,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: IndexedStack(index: _index, children: pages),
            ),
          ),
          const PetBubble(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: c.surfaceSolid,
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final tab = _tabs[i];
              final selected = i == _index;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _index = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(tab.icon, size: 24, color: selected ? c.accent : c.faint),
                        const SizedBox(height: 3),
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected ? c.accent : c.faint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabDef {
  final String label;
  final IconData icon;
  const _TabDef(this.label, this.icon);
}
