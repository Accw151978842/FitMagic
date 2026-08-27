import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_base.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/body_silhouette.dart';
import '../widgets/section_card.dart';

/// 「我」個人檔案頁：身材量度（可編輯、本機儲存）、3D 虛擬人（跟量度變形）
/// 同真實化底圖。所有指標由真實輸入即時計算。
class ProfileScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onThemeToggle;
  const ProfileScreen({super.key, required this.isDark, required this.onThemeToggle});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _fitHeatOn = false;
  double _rotate = 0; // 虛擬人旋轉角度（示意）
  bool _generating = false;

  void _openEditSheet() {
    final s = context.read<AppState>();
    final b = s.body;
    final ctrls = {
      '身高 (cm)': TextEditingController(text: b.heightCm.toStringAsFixed(0)),
      '體重 (kg)': TextEditingController(text: b.weightKg.toStringAsFixed(0)),
      '胸圍 (cm)': TextEditingController(text: b.chestCm.toStringAsFixed(0)),
      '腰圍 (cm)': TextEditingController(text: b.waistCm.toStringAsFixed(0)),
      '臀圍 (cm)': TextEditingController(text: b.hipCm.toStringAsFixed(0)),
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final c = sheetCtx.colors;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s5),
            decoration: BoxDecoration(color: c.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('輸入你嘅身材量度', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
                const SizedBox(height: 6),
                Text('資料只存喺你部機，用嚟計 BMI、體型同建議尺碼。', style: TextStyle(fontSize: 12.5, color: c.muted)),
                const SizedBox(height: AppSpace.s4),
                ...ctrls.entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s3),
                      child: TextField(
                        controller: e.value,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                        decoration: InputDecoration(
                          labelText: e.key,
                          filled: true,
                          fillColor: c.surface2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide.none),
                        ),
                      ),
                    )),
                const SizedBox(height: AppSpace.s2),
                PrimaryButton(
                  label: '儲存並重新計算',
                  icon: Icons.calculate_rounded,
                  onTap: () {
                    double parse(String label, double fallback, double min, double max) {
                      final v = double.tryParse(ctrls[label]!.text) ?? fallback;
                      return v.clamp(min, max);
                    }

                    final nb = BodyProfile(
                      heightCm: parse('身高 (cm)', b.heightCm, 120, 220),
                      weightKg: parse('體重 (kg)', b.weightKg, 30, 200),
                      chestCm: parse('胸圍 (cm)', b.chestCm, 60, 140),
                      waistCm: parse('腰圍 (cm)', b.waistCm, 45, 130),
                      hipCm: parse('臀圍 (cm)', b.hipCm, 60, 150),
                    );
                    s.updateBody(nb);
                    Navigator.of(sheetCtx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已更新！你係${nb.bodyShape}，BMI ${nb.bmi.toStringAsFixed(1)}')),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _regenerateBase() async {
    if (_generating) return;
    final s = context.read<AppState>();
    final b = s.body;
    setState(() => _generating = true);
    try {
      final resp = await http
          .post(
            Uri.parse('${getApiBase()}/api/generate-base'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'height': b.heightCm,
              'weight': b.weightKg,
              'chest': b.chestCm,
              'waist': b.waistCm,
              'hip': b.hipCm,
              'bodyType': b.bodyShape,
              'skinTone': s.skinTone,
              'hairStyle': s.hairStyle,
            }),
          )
          .timeout(const Duration(seconds: 180));
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final img = data['image'] as String?;
      if (img == null) {
        throw Exception((data['error'] ?? '生成失敗').toString());
      }
      final b64 = img.contains(',') ? img.split(',').last : img;
      if (!mounted) return;
      s.markBaseImageGenerated(imageB64: b64);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('擬真底圖生成完成！底圖按你嘅量度、膚色同髮型生成')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('生成失敗，請過一陣再試（$e）')),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<AppState>();
    final b = s.body;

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
                        PillButton(label: '重設視角', icon: Icons.replay_rounded, onTap: () => setState(() => _rotate = 0)),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    GestureDetector(
                      onHorizontalDragUpdate: (d) => setState(() => _rotate += d.delta.dx * 0.02),
                      child: Container(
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
                            Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.001)
                                ..rotateY(_rotate),
                              child: CustomPaint(
                                size: const Size(180, 320),
                                painter: BodySilhouettePainter(
                                  body: b,
                                  color: c.text.withValues(alpha: 0.55),
                                  heatOn: _fitHeatOn,
                                  skinTone: s.skinTone,
                                  hairStyle: s.hairStyle,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 14,
                              left: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: c.surfaceSolid.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(12)),
                                child: Text(
                                  s.bodyEdited ? '已按你嘅量度生成' : '示範體型 · 撳「編輯」輸入你嘅量度',
                                  style: TextStyle(fontSize: 11, color: c.muted, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(color: c.surfaceSolid.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(20)),
                                child: Text('左右拖動旋轉 · 身形跟你嘅量度即時變', style: TextStyle(fontSize: 11.5, color: c.muted)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '虛擬人外觀',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('膚色', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.muted)),
                          const SizedBox(height: AppSpace.s2),
                          Row(
                            children: List.generate(kSkinTones.length, (i) {
                              final selected = s.skinTone == i;
                              return GestureDetector(
                                onTap: () => s.setAppearance(skin: i),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: kSkinTones[i],
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected ? c.accent : c.border,
                                      width: selected ? 3 : 1,
                                    ),
                                  ),
                                  child: selected ? Icon(Icons.check_rounded, size: 18, color: c.accent) : null,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Text('髮型', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.muted)),
                          const SizedBox(height: AppSpace.s2),
                          Row(
                            children: List.generate(kHairStyles.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(right: AppSpace.s2),
                                child: PillButton(
                                  label: kHairStyles[i],
                                  selected: s.hairStyle == i,
                                  onTap: () => s.setAppearance(hair: i),
                                ),
                              );
                            }),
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
                                Text(b.bodyShape, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.accent)),
                                const SizedBox(height: 6),
                                Text(b.bodyShapeAdvice, style: TextStyle(color: c.text, height: 1.5)),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Row(
                            children: [
                              Expanded(child: _StatTile(label: 'BMI（${b.bmiCategory}）', value: b.bmi.toStringAsFixed(1), unit: 'kg/m²')),
                              const SizedBox(width: AppSpace.s3),
                              Expanded(child: _StatTile(label: '腰臀比', value: b.whr.toStringAsFixed(2), unit: 'WHR')),
                            ],
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Row(
                            children: [
                              Expanded(child: _StatTile(label: '頭身比', value: b.headRatio.toStringAsFixed(1), unit: ':1')),
                              const SizedBox(width: AppSpace.s3),
                              Expanded(child: _StatTile(label: '腿長比', value: b.legRatio.toStringAsFixed(2), unit: '')),
                            ],
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpace.s3),
                            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.sm)),
                            child: Text(
                              '建議尺碼：上衣 ${b.suggestSize('上衣')} · 外套 ${b.suggestSize('外套')} · 褲 ${b.suggestSize('褲')} · 連身裙 ${b.suggestSize('連身裙')}',
                              style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '身材量度',
                      trailing: PillButton(label: '編輯', icon: Icons.edit_rounded, onTap: _openEditSheet),
                      child: Column(
                        children: [
                          _MeasureRow('身高', '${b.heightCm.toStringAsFixed(0)} cm'),
                          _MeasureRow('體重', '${b.weightKg.toStringAsFixed(0)} kg'),
                          _MeasureRow('胸圍', '${b.chestCm.toStringAsFixed(0)} cm'),
                          _MeasureRow('腰圍', '${b.waistCm.toStringAsFixed(0)} cm'),
                          _MeasureRow('臀圍', '${b.hipCm.toStringAsFixed(0)} cm'),
                          if (!s.bodyEdited)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline_rounded, size: 14, color: c.faint),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text('以上係示範數值，撳「編輯」輸入你自己嘅量度。', style: TextStyle(fontSize: 11.5, color: c.faint)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    SectionCard(
                      title: '真實化底圖',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI 按你嘅量度、膚色同髮型生成擬真模特兒相，用嚟做試裝底圖，唔會用你自己嘅相。', style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.5)),
                          const SizedBox(height: AppSpace.s3),
                          Container(
                            height: s.baseImageB64 != null ? 340 : 160,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              gradient: s.baseImageGeneratedAt != null
                                  ? LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [c.warm.withValues(alpha: 0.5), c.surface2],
                                    )
                                  : null,
                              color: s.baseImageGeneratedAt == null ? c.surface2 : null,
                            ),
                            child: _generating
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: c.accent)),
                                        const SizedBox(height: 10),
                                        Text('AI 生成緊擬真底圖…大約要半分鐘到一分鐘', style: TextStyle(fontSize: 12, color: c.muted)),
                                      ],
                                    ),
                                  )
                                : s.baseImageB64 != null
                                    ? Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Positioned.fill(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(AppRadius.md),
                                              child: Image.memory(
                                                base64Decode(s.baseImageB64!),
                                                fit: BoxFit.contain,
                                                gaplessPlayback: true,
                                              ),
                                            ),
                                          ),
                                          if (s.baseImageGeneratedAt != null)
                                            Positioned(
                                              bottom: 8,
                                              right: 10,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withValues(alpha: 0.45),
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  '生成於 ${_fmtTime(s.baseImageGeneratedAt!)}',
                                                  style: const TextStyle(fontSize: 10.5, color: Colors.white),
                                                ),
                                              ),
                                            ),
                                        ],
                                      )
                                    : s.baseImageGeneratedAt != null
                                        ? Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              CustomPaint(
                                                size: const Size(90, 150),
                                                painter: BodySilhouettePainter(body: b, color: c.accent.withValues(alpha: 0.7), heatOn: false),
                                              ),
                                              Positioned(
                                                bottom: 8,
                                                right: 10,
                                                child: Text(
                                                  '生成於 ${_fmtTime(s.baseImageGeneratedAt!)}',
                                                  style: TextStyle(fontSize: 10.5, color: c.faint),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Center(child: Icon(Icons.image_rounded, size: 48, color: c.faint)),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          PrimaryButton(
                            label: _generating ? '生成緊…' : (s.baseImageGeneratedAt == null ? '生成底圖' : '重新生成底圖'),
                            icon: Icons.refresh_rounded,
                            onTap: _regenerateBase,
                          ),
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

  static String _fmtTime(DateTime t) =>
      '${t.month}/${t.day} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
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
