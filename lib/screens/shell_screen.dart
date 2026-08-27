import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_bubble.dart';
import '../widgets/section_card.dart';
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

class _ShellScreenState extends State<ShellScreen> with SingleTickerProviderStateMixin {
  int _index = 0;
  AppState? _listening;
  bool _onboardShown = false;

  late final AnimationController _tabFade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = context.read<AppState>();
    if (_listening != s) {
      _listening?.removeListener(_onStateChanged);
      _listening = s..addListener(_onStateChanged);
    }
    _maybeShowOnboarding(s);
  }

  void _switchTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    _tabFade.forward(from: 0);
  }

  void _onStateChanged() {
    final s = _listening;
    if (s == null) return;
    final req = s.requestedTab;
    if (req != null && req != _index) {
      s.clearTabRequest();
      _switchTab(req);
    } else if (req != null) {
      s.clearTabRequest();
    }
    _maybeShowOnboarding(s);
  }

  void _maybeShowOnboarding(AppState s) {
    if (_onboardShown || !s.loaded || s.onboarded) return;
    _onboardShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showOnboarding(s);
    });
  }

  void _showOnboarding(AppState s) {
    int step = 0;
    const steps = [
      ('📏', '輸入你嘅身材', '撳頂部頭像入「我」頁，填低身高、體重、三圍，即刻生成你嘅專屬虛擬人。量度資料只存喺你部機。'),
      ('👗', '揀衫試裝', '試裝頁揀件上衣，仲可以加埋條褲多層試裝，一撳即刻睇上身效果同合身分析。'),
      ('🍡', '湯圓陪住你', '右下角嘅湯圓識答穿搭、天氣、尺碼問題，仲會記住你嘅喜好，越傾越懂你。'),
    ];
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) {
          final c = dCtx.colors;
          final st = steps[step];
          return Dialog(
            backgroundColor: c.surfaceSolid,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(st.$1, style: const TextStyle(fontSize: 44)),
                  const SizedBox(height: AppSpace.s3),
                  Text(st.$2, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.text)),
                  const SizedBox(height: AppSpace.s2),
                  Text(st.$3, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, height: 1.55, color: c.muted)),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(steps.length, (i) => Container(
                      width: i == step ? 18 : 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == step ? c.accent : c.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(),
                          child: Text('跳過', style: TextStyle(color: c.faint, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s2),
                      Expanded(
                        flex: 2,
                        child: PrimaryButton(
                          label: step < steps.length - 1 ? '下一步' : '開始使用',
                          onTap: () {
                            if (step < steps.length - 1) {
                              setD(() => step++);
                            } else {
                              Navigator.of(dCtx).pop();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).then((_) => s.markOnboarded());
  }

  @override
  void dispose() {
    _tabFade.dispose();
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
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.25, end: 1).animate(
                  CurvedAnimation(parent: _tabFade, curve: Curves.easeOutCubic),
                ),
                child: IndexedStack(index: _index, children: pages),
              ),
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
                  onTap: () => _switchTab(i),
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
