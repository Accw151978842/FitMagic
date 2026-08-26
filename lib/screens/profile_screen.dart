import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

/// 「我」個人檔案頁：身材量度、3D 虛擬人（示意）同真實化底圖。
/// 透過各主頁面 header 嘅 avatar 進入，對應 web demo `#page-me`。
class ProfileScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onThemeToggle;
  const ProfileScreen({super.key, required this.isDark, required this.onThemeToggle});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _fitHeatOn = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c.bgGradient),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              AppHeader(
                title: '我',
                subtitle: '身材量度、3D 虛擬人同真實化底圖',
                onAvatarTap: () => Navigator.of(context).pop(),
                onBack: () => Navigator.of(context).pop(),
                showBack: true,
                onThemeToggle: widget.onThemeToggle,
                isDark: widget.isDark,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PillButton(
                          label: '合身色帶 · ${_fitHeatOn ? "開" : "關"}',
                          selected: _fitHeatOn,
                          onTap: () => setState(() => _fitHeatOn = !_fitHeatOn),
                        ),
                        const SizedBox(width: AppSpace.s2),
                        PillButton(label: '重設視角', icon: Icons.replay_rounded, onTap: () {}),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Container(
                      height: 380,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.warm.withValues(alpha: 0.35), c.surface2],
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(Icons.accessibility_new_rounded, size: 160, color: c.text.withValues(alpha: 0.55)),
                          Positioned(
                            bottom: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(color: c.surfaceSolid.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(20)),
                              child: Text('單指拖動旋轉 · 雙指縮放', style: TextStyle(fontSize: 11.5, color: c.muted)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '你嘅體型',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpace.s4),
                            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('沙漏形', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.accent)),
                                const SizedBox(height: 6),
                                Text('收腰剪裁最有利，避免直筒寬鬆蓋過腰線。', style: TextStyle(color: c.text, height: 1.5)),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Row(
                            children: [
                              Expanded(child: _StatTile(label: 'BMI', value: '20.8', unit: 'kg/m²')),
                              const SizedBox(width: AppSpace.s3),
                              Expanded(child: _StatTile(label: '腰臀比', value: '0.78', unit: 'WHR')),
                            ],
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Row(
                            children: [
                              Expanded(child: _StatTile(label: '頭身比', value: '7.4', unit: ':1')),
                              const SizedBox(width: AppSpace.s3),
                              Expanded(child: _StatTile(label: '腿長比', value: '0.48', unit: '')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '身材量度',
                      trailing: PillButton(label: '編輯', icon: Icons.edit_rounded, onTap: () {}),
                      child: Column(
                        children: const [
                          _MeasureRow('身高', '168 cm'),
                          _MeasureRow('體重', '58 kg'),
                          _MeasureRow('胸圍', '86 cm'),
                          _MeasureRow('腰圍', '68 cm'),
                          _MeasureRow('臀圍', '92 cm'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '真實化底圖',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('由 3D 人台生成擬真模特兒相，用嚈做試裝底圖，唔會用你自己嘅相。', style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.5)),
                          const SizedBox(height: AppSpace.s3),
                          Container(
                            height: 160,
                            width: double.infinity,
                            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                            child: Icon(Icons.image_rounded, size: 48, color: c.faint),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          PrimaryButton(label: '重新生成底圖', icon: Icons.refresh_rounded, onTap: () {}),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  const _StatTile({required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3, vertical: AppSpace.s3),
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: c.muted)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: c.text)),
              const SizedBox(width: 3),
              Text(unit, style: TextStyle(fontSize: 11, color: c.faint)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MeasureRow extends StatelessWidget {
  final String label;
  final String value;
  const _MeasureRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: c.muted))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
        ],
      ),
    );
  }
}
