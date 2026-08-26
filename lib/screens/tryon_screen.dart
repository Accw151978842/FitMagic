import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

class TryOnScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const TryOnScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen> {
  String? _selectedGarment = '純棉圓領Tee';
  String _garmentType = '上衣';
  bool _generating = false;
  bool _hasResult = false;

  Future<void> _generate() async {
    setState(() => _generating = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _generating = false;
      _hasResult = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        AppHeader(
          title: '試裝',
          subtitle: '揀件衫，睇下著落自己身形係咩樣',
          onAvatarTap: widget.onAvatarTap,
          onThemeToggle: widget.onThemeToggle,
          isDark: widget.isDark,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionCard(
                title: '揀件衫',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(20)),
                  child: Text('底圖已準備好 ✓', style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w600)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _SourceTile(icon: Icons.checkroom_rounded, label: '由衣櫃揀', hint: '2 件', onTap: () {})),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(child: _SourceTile(icon: Icons.upload_rounded, label: '即場上傳', hint: '影相／揀圖', onTap: () {})),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(child: _SourceTile(icon: Icons.storefront_rounded, label: '由商城帶入', hint: '示範商品', onTap: () {})),
                      ],
                    ),
                    if (_selectedGarment != null) ...[
                      const SizedBox(height: AppSpace.s4),
                      Container(
                        padding: const EdgeInsets.all(AppSpace.s3),
                        decoration: BoxDecoration(
                          color: c.surface2,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: c.border, style: BorderStyle.solid),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(color: c.surfaceSolid, borderRadius: BorderRadius.circular(AppRadius.sm)),
                              child: Icon(Icons.checkroom_outlined, color: c.faint),
                            ),
                            const SizedBox(width: AppSpace.s3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_selectedGarment!, style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
                                  Text('$_selectedGarment · 4KB', style: TextStyle(fontSize: 12, color: c.muted)),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      PillButton(label: '建議尺碼 M ›', selected: false, onTap: () {}),
                                      const SizedBox(width: 6),
                                      PillButton(label: '移除', onTap: () => setState(() => _selectedGarment = null)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.s3),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3, vertical: 10),
                        decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
                        child: Row(
                          children: [
                            Icon(Icons.person_outline_rounded, size: 16, color: c.accent),
                            const SizedBox(width: 6),
                            Text('來源：', style: TextStyle(fontSize: 12.5, color: c.accent, fontWeight: FontWeight.w700)),
                            Text(_selectedGarment!, style: TextStyle(fontSize: 12.5, color: c.accent, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s5),
                    Text('衣服類型（會用嚈揀尺碼表）', style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: AppSpace.s2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.surface2,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: c.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _garmentType,
                          isExpanded: true,
                          icon: Icon(Icons.expand_more_rounded, color: c.muted),
                          items: ['上衣', '外套', '褲', '連身裙']
                              .map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: c.text))))
                              .toList(),
                          onChanged: (v) => setState(() => _garmentType = v ?? _garmentType),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s5),
                    PrimaryButton(
                      label: _generating ? '生成中...' : '生成上身效果',
                      icon: Icons.auto_awesome_rounded,
                      onTap: _generating ? null : _generate,
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      '＊ 相片只會即時用嚈生成，唔會存落伺服器；成功之後會自動幫你存入衣櫃嘅「試裝記錄」。',
                      style: TextStyle(fontSize: 11.5, color: c.faint, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              SectionCard(
                title: '上身效果',
                child: SizedBox(
                  height: 320,
                  child: _generating
                      ? Center(child: CircularProgressIndicator(color: c.accent))
                      : _hasResult
                          ? _AvatarPreview(color: c)
                          : Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.checkroom_rounded, size: 40, color: c.faint),
                                  const SizedBox(height: 8),
                                  Text('撳「生成上身效果」試下', style: TextStyle(color: c.faint, fontSize: 13)),
                                ],
                              ),
                            ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvatarPreview extends StatelessWidget {
  final AppColors color;
  const _AvatarPreview({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.surface2,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.accessibility_new_rounded, size: 96, color: color.accent.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Text('模擬 3D 上身效果', style: TextStyle(color: color.muted, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;
  const _SourceTile({required this.icon, required this.label, required this.hint, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4, horizontal: 6),
        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          children: [
            Icon(icon, color: c.accent, size: 22),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.text), textAlign: TextAlign.center),
            const SizedBox(height: 2),
            Text(hint, style: TextStyle(fontSize: 10.5, color: c.faint)),
          ],
        ),
      ),
    );
  }
}
