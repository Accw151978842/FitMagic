import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/body_silhouette.dart';
import '../widgets/section_card.dart';

/// 試裝頁：由衣櫃／上傳／商城帶入衣服，按你嘅真實量度生成上身效果，
/// 真計建議尺碼，完成後自動存入衣櫃「試裝記錄」。
class TryOnScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const TryOnScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen> {
  ClothingItem? _garment;
  ClothingItem? _bottom; // 多層試裝：搭埋褲（可選）
  String _garmentType = '上衣';
  bool _generating = false;
  TryonRecord? _result;
  ui.Image? _garmentTex; // 件衫真相做紋理
  ui.Image? _bottomTex;
  final _picker = ImagePicker();
  AppState? _listening;

  /// 設定主體衣服，同時解碼張相做紋理
  void _setGarment(ClothingItem? g, {String? type}) {
    setState(() {
      _garment = g;
      if (type != null) _garmentType = type;
      _result = null;
      _garmentTex = null;
      if (g != null && g.type == '褲') _bottom = null; // 主體係褲就唔使叠褲
    });
    final b64 = g?.imageB64;
    if (b64 != null) {
      _decodeTex(b64).then((img) {
        if (mounted && _garment?.imageB64 == b64) setState(() => _garmentTex = img);
      });
    }
  }

  void _setBottom(ClothingItem? g) {
    setState(() {
      _bottom = g;
      _result = null;
      _bottomTex = null;
    });
    final b64 = g?.imageB64;
    if (b64 != null) {
      _decodeTex(b64).then((img) {
        if (mounted && _bottom?.imageB64 == b64) setState(() => _bottomTex = img);
      });
    }
  }

  static Future<ui.Image?> _decodeTex(String b64) async {
    try {
      return await decodeImageFromList(base64Decode(b64));
    } catch (_) {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = context.read<AppState>();
    if (_listening != s) {
      _listening?.removeListener(_checkPending);
      _listening = s..addListener(_checkPending);
    }
    _checkPending();
  }

  @override
  void dispose() {
    _listening?.removeListener(_checkPending);
    super.dispose();
  }

  void _checkPending() {
    final s = _listening;
    if (s == null || s.pendingGarment == null) return;
    final g = s.takePendingGarment();
    if (g != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _setGarment(g, type: g.type);
      });
    }
  }

  // ---------- 來源1：由衣櫃揀 ----------
  void _pickFromWardrobe() {
    final s = context.read<AppState>();
    if (s.wardrobe.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('衣櫃仲係空嘅～去「衣櫃」頁上傳，或者由商城帶入。')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final c = sheetCtx.colors;
        return Container(
          padding: const EdgeInsets.all(AppSpace.s5),
          decoration: BoxDecoration(color: c.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('由衣櫃揀一件', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: s.wardrobe.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s3),
                  itemBuilder: (context, i) {
                    final item = s.wardrobe[i];
                    return InkWell(
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _setGarment(item, type: item.type);
                      },
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: item.imageB64 != null
                                  ? Image.memory(base64Decode(item.imageB64!), width: 92, height: 92, fit: BoxFit.cover)
                                  : Container(
                                      width: 92,
                                      height: 92,
                                      color: item.swatch != null ? Color(item.swatch!) : c.accentSoft,
                                      child: const Icon(Icons.checkroom_rounded, color: Colors.white, size: 34),
                                    ),
                            ),
                            const SizedBox(height: 6),
                            Text(item.name, style: TextStyle(fontSize: 11.5, color: c.text, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------- 來源2：即場上傳 ----------
  Future<void> _uploadNow() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 480, imageQuality: 55);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      _setGarment(ClothingItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: '即場上傳嘅衫',
        type: _garmentType,
        imageB64: base64Encode(bytes),
        source: 'tryon-upload',
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('揀相失敗：$e')));
    }
  }

  // ---------- 搭埋褲：多層試裝 ----------
  static final List<ClothingItem> _presetBottoms = [
    ClothingItem(id: 'pb1', name: '牛仔褲', type: '褲', swatch: 0xFF5B7BA6, source: 'preset'),
    ClothingItem(id: 'pb2', name: '卡其闊腳褲', type: '褲', swatch: 0xFFB59E7E, source: 'preset'),
    ClothingItem(id: 'pb3', name: '黑色直筒褲', type: '褲', swatch: 0xFF3A3A3E, source: 'preset'),
  ];

  void _pickBottom() {
    final s = context.read<AppState>();
    final options = [
      ...s.wardrobe.where((e) => e.type == '褲'),
      ..._presetBottoms,
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final c = sheetCtx.colors;
        return Container(
          padding: const EdgeInsets.all(AppSpace.s5),
          decoration: BoxDecoration(color: c.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('搭埋邊條褲？', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
              const SizedBox(height: 4),
              Text('衣櫃嘅褲排先，後面係示範褲。', style: TextStyle(fontSize: 12, color: c.muted)),
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s3),
                  itemBuilder: (context, i) {
                    final item = options[i];
                    return InkWell(
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _setBottom(item);
                      },
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: item.imageB64 != null
                                  ? Image.memory(base64Decode(item.imageB64!), width: 92, height: 92, fit: BoxFit.cover)
                                  : Container(
                                      width: 92,
                                      height: 92,
                                      color: item.swatch != null ? Color(item.swatch!) : c.accentSoft,
                                      child: const Icon(Icons.checkroom_rounded, color: Colors.white, size: 34),
                                    ),
                            ),
                            const SizedBox(height: 6),
                            Text(item.name, style: TextStyle(fontSize: 11.5, color: c.text, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------- 來源3：由商城帶入 ----------
  void _fromShop() {
    context.read<AppState>().requestTab(2);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('去商城撳任何一件商品嘅「試裝睇下」，就會自動帶返嚟呢度。')),
    );
  }

  // ---------- 生成 ----------
  Future<void> _generate() async {
    final s = context.read<AppState>();
    if (_garment == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('先揀件衫：由衣櫃、上傳或者商城帶入。')));
      return;
    }
    setState(() {
      _generating = true;
      _result = null;
    });
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    final g = _garment!;
    final size = s.body.suggestSize(_garmentType);
    final bottom = _garmentType == '褲' ? null : _bottom;
    final record = TryonRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      garmentName: g.name,
      garmentType: _garmentType,
      size: size,
      bodyShape: s.body.bodyShape,
      imageB64: g.imageB64,
      swatch: g.swatch,
      bottomName: bottom?.name,
      bottomSize: bottom != null ? s.body.suggestSize('褲') : null,
      bottomSwatch: bottom?.swatch,
    );
    s.addTryon(record); // 自動存入衣櫃「試裝記錄」
    setState(() {
      _generating = false;
      _result = record;
    });
  }

  /// 按量度同尺碼表真計各部位鬆緊
  List<(String, String, Color)> _fitDetails(BodyProfile b) {
    (String, Color) level(double cm, double lo, double hi) {
      if (cm < lo) return ('寬鬆', const Color(0xFF6FA8DC));
      if (cm > hi) return ('貼身', const Color(0xFFE8B94B));
      return ('啱身', const Color(0xFF7BC47F));
    }

    late List<(String, String, Color)> list;
    switch (_garmentType) {
      case '褲':
        final w = level(b.waistCm, 62, 78);
        final h = level(b.hipCm, 84, 98);
        list = [('腰', w.$1, w.$2), ('臀', h.$1, h.$2)];
        break;
      case '連身裙':
        final c1 = level(b.chestCm, 80, 92);
        final w = level(b.waistCm, 62, 76);
        final h = level(b.hipCm, 84, 98);
        list = [('胸', c1.$1, c1.$2), ('腰', w.$1, w.$2), ('臀', h.$1, h.$2)];
        break;
      default:
        final sh = level(b.chestCm * 1.12, 88, 104);
        final c1 = level(b.chestCm, 78, 94);
        final w = level(b.waistCm, 60, 80);
        list = [('肩', sh.$1, sh.$2), ('胸', c1.$1, c1.$2), ('腰', w.$1, w.$2)];
    }
    // 搭咗褲嘅話，加埋褲嘅合身分析
    if (_bottom != null && _garmentType != '褲') {
      final w = level(b.waistCm, 62, 78);
      final h = level(b.hipCm, 84, 98);
      list = [...list, ('褲腰', w.$1, w.$2), ('褲臀', h.$1, h.$2)];
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<AppState>();
    final b = s.body;
    final suggested = b.suggestSize(_garmentType);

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
                  child: Text(
                    s.bodyEdited ? '底圖已按你量度準備好 ✓' : '用緊示範身形',
                    style: TextStyle(fontSize: 11.5, color: c.muted, fontWeight: FontWeight.w600),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _SourceTile(icon: Icons.checkroom_rounded, label: '由衣櫃揀', hint: '${s.wardrobe.length} 件', onTap: _pickFromWardrobe)),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(child: _SourceTile(icon: Icons.upload_rounded, label: '即場上傳', hint: '影相／揀圖', onTap: _uploadNow)),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(child: _SourceTile(icon: Icons.storefront_rounded, label: '由商城帶入', hint: '示範商品', onTap: _fromShop)),
                      ],
                    ),
                    if (_garment != null) ...[
                      const SizedBox(height: AppSpace.s4),
                      Container(
                        padding: const EdgeInsets.all(AppSpace.s3),
                        decoration: BoxDecoration(
                          color: c.surface2,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: c.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: _garment!.imageB64 != null
                                  ? Image.memory(base64Decode(_garment!.imageB64!), width: 56, height: 56, fit: BoxFit.cover)
                                  : Container(
                                      width: 56,
                                      height: 56,
                                      color: _garment!.swatch != null ? Color(_garment!.swatch!) : c.accentSoft,
                                      child: const Icon(Icons.checkroom_outlined, color: Colors.white),
                                    ),
                            ),
                            const SizedBox(width: AppSpace.s3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_garment!.name, style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
                                  Text(
                                    _garment!.source == 'shop' ? '來源：商城' : (_garment!.source == 'tryon-upload' ? '來源：即場上傳' : '來源：衣櫃'),
                                    style: TextStyle(fontSize: 12, color: c.muted),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      PillButton(label: '建議尺碼 $suggested', selected: true, onTap: () {}),
                                      const SizedBox(width: 6),
                                      PillButton(label: '移除', onTap: () => _setGarment(null)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s5),
                    Text('衣服類型（會用嚟揀尺碼表）', style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600)),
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
                    if (_garmentType != '褲') ...[
                      const SizedBox(height: AppSpace.s4),
                      Text('多層試裝（可選）', style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: AppSpace.s2),
                      _bottom == null
                          ? PillButton(label: '＋ 搭埋條褲一齊試', icon: Icons.add_rounded, onTap: _pickBottom)
                          : Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: _bottom!.swatch != null ? Color(_bottom!.swatch!) : c.accentSoft,
                                    image: _bottom!.imageB64 != null
                                        ? DecorationImage(image: MemoryImage(base64Decode(_bottom!.imageB64!)), fit: BoxFit.cover)
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: AppSpace.s2),
                                Expanded(
                                  child: Text('搭咗：${_bottom!.name}（建議 ${b.suggestSize('褲')}）',
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.text)),
                                ),
                                PillButton(label: '換', onTap: _pickBottom),
                                const SizedBox(width: 6),
                                PillButton(label: '除低', onTap: () => _setBottom(null)),
                              ],
                            ),
                    ],
                    const SizedBox(height: AppSpace.s5),
                    PrimaryButton(
                      label: _generating ? '生成中...' : '生成上身效果',
                      icon: Icons.auto_awesome_rounded,
                      onTap: _generating ? null : _generate,
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      '＊ 相片只會喺你部機處理，唔會存落伺服器；成功之後會自動幫你存入衣櫃嘅「試裝記錄」。',
                      style: TextStyle(fontSize: 11.5, color: c.faint, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              SectionCard(
                title: '上身效果',
                child: SizedBox(
                  height: _result != null ? 420 : 320,
                  child: _generating
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: c.accent),
                              const SizedBox(height: 12),
                              Text('生成緊上身效果…', style: TextStyle(color: c.muted, fontSize: 12.5)),
                            ],
                          ),
                        )
                      : _result != null
                          ? _ResultView(
                              record: _result!,
                              body: b,
                              garment: _garment,
                              bottom: _bottom,
                              garmentTex: _garmentTex,
                              bottomTex: _bottomTex,
                              skinTone: s.skinTone,
                              hairStyle: s.hairStyle,
                              fits: _fitDetails(b),
                            )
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

class _ResultView extends StatelessWidget {
  final TryonRecord record;
  final BodyProfile body;
  final ClothingItem? garment;
  final ClothingItem? bottom;
  final ui.Image? garmentTex;
  final ui.Image? bottomTex;
  final int skinTone;
  final int hairStyle;
  final List<(String, String, Color)> fits;
  const _ResultView({
    required this.record,
    required this.body,
    required this.garment,
    required this.bottom,
    required this.garmentTex,
    required this.bottomTex,
    required this.skinTone,
    required this.hairStyle,
    required this.fits,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final garmentColor = garment?.swatch != null ? Color(garment!.swatch!) : c.accent;
    final showBottom = record.bottomName != null && record.garmentType != '褲';
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.warm.withValues(alpha: 0.35), c.surface2],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(150, 265),
                  painter: BodySilhouettePainter(
                    body: body,
                    color: c.text.withValues(alpha: 0.5),
                    skinTone: skinTone,
                    hairStyle: hairStyle,
                  ),
                ),
                // 先畫褲（底層），再畫上衣，就有多層叠穿效果
                if (showBottom)
                  CustomPaint(
                    size: const Size(150, 265),
                    painter: GarmentOverlayPainter(
                      body: body,
                      garmentColor: record.bottomSwatch != null ? Color(record.bottomSwatch!) : const Color(0xFF5B7BA6),
                      garmentType: '褲',
                      texture: bottomTex,
                    ),
                  ),
                CustomPaint(
                  size: const Size(150, 265),
                  painter: GarmentOverlayPainter(
                    body: body,
                    garmentColor: garmentColor,
                    garmentType: record.garmentType,
                    texture: garmentTex,
                  ),
                ),
                if (garment?.imageB64 != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Image.memory(base64Decode(garment!.imageB64!), width: 58, height: 58, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 4),
                        Text('原圖', style: TextStyle(fontSize: 10, color: c.faint)),
                      ],
                    ),
                  ),
                Positioned(
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: c.surfaceSolid.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(16)),
                    child: Text('示範版以剪影模擬 · 正式版會出真實試裝相', style: TextStyle(fontSize: 10.5, color: c.muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
              child: Text(
                record.bottomName != null
                    ? '${record.garmentType} ${record.size} · 褲 ${record.bottomSize}'
                    : '建議尺碼 ${record.size}',
                style: TextStyle(fontWeight: FontWeight.w900, color: c.accent, fontSize: 14),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: fits
                    .map((f) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: f.$3.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: f.$3.withValues(alpha: 0.5)),
                          ),
                          child: Text('${f.$1}·${f.$2}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c.text)),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        Row(
          children: [
            Icon(Icons.check_circle_rounded, size: 15, color: const Color(0xFF7BC47F)),
            const SizedBox(width: 6),
            Expanded(
              child: Text('已自動存入衣櫃「試裝記錄」', style: TextStyle(fontSize: 12, color: c.muted)),
            ),
          ],
        ),
      ],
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
