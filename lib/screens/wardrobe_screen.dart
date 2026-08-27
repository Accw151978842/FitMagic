import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

/// 衣櫃頁：真上傳（image_picker）、本機儲存、試裝記錄。
class WardrobeScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const WardrobeScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  final _picker = ImagePicker();
  bool _picking = false;
  String _filter = '全部'; // 分類篩選
  String _query = ''; // 搜尋關鍵字
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 480, imageQuality: 55);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final b64 = base64Encode(bytes);
      if (!mounted) return;
      _askNameAndType(b64);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('揀相失敗：$e')));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _askNameAndType(String b64) {
    final nameCtrl = TextEditingController();
    String type = '上衣';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final c = sheetCtx.colors;
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(AppSpace.s5),
              decoration: BoxDecoration(color: c.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image.memory(base64Decode(b64), width: 64, height: 64, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: AppSpace.s3),
                      Expanded(
                        child: Text('幫呢件衫改個名', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      hintText: '例如：白色oversized Tee',
                      filled: true,
                      fillColor: c.surface2,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  Wrap(
                    spacing: 8,
                    children: ['上衣', '外套', '褲', '連身裙']
                        .map((t) => PillButton(label: t, selected: type == t, onTap: () => setSheet(() => type = t)))
                        .toList(),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  PrimaryButton(
                    label: '加入衣櫃',
                    icon: Icons.checkroom_rounded,
                    onTap: () {
                      final name = nameCtrl.text.trim().isEmpty ? '未命名$type' : nameCtrl.text.trim();
                      context.read<AppState>().addClothing(ClothingItem(
                            id: DateTime.now().microsecondsSinceEpoch.toString(),
                            name: name,
                            type: type,
                            imageB64: b64,
                            source: 'upload',
                          ));
                      Navigator.of(sheetCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('「$name」已加入衣櫃')));
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(ClothingItem item) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('刪除呢件衫？'),
        content: Text('「${item.name}」會由衣櫃移除，試裝記錄唔受影響。'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dCtx).pop(), child: const Text('取消')),
          TextButton(
            onPressed: () {
              context.read<AppState>().removeClothing(item.id);
              Navigator.of(dCtx).pop();
            },
            child: const Text('刪除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<AppState>();
    final all = s.wardrobe;
    final clothes = all.where((e) {
      final typeOk = _filter == '全部' || e.type == _filter;
      final q = _query.trim().toLowerCase();
      final queryOk = q.isEmpty || e.name.toLowerCase().contains(q);
      return typeOk && queryOk;
    }).toList();
    final records = s.tryons;

    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        AppHeader(
          title: '衣櫃',
          subtitle: '影低你嘅衫，襯衫試裝都用得',
          onAvatarTap: widget.onAvatarTap,
          onThemeToggle: widget.onThemeToggle,
          isDark: widget.isDark,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 穿搭統計卡
              if (all.isNotEmpty || records.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpace.s4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [c.accentSoft, c.surface2]),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    children: [
                      _StatItem(label: '衣櫃單品', value: '${all.length}', color: c.accent, textColor: c.text),
                      _StatDivider(color: c.border),
                      _StatItem(label: '今月試裝', value: '${s.tryonsThisMonth}', color: c.accent, textColor: c.text),
                      _StatDivider(color: c.border),
                      _StatItem(label: '最常試', value: s.mostTriedType ?? '—', color: c.accent, textColor: c.text),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s4),
              ],
              SectionCard(
                title: '我嘅衫（${all.length}）',
                trailing: PillButton(
                  label: _picking ? '揀緊…' : '＋上傳',
                  icon: Icons.add_photo_alternate_rounded,
                  onTap: _upload,
                ),
                child: all.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpace.s5),
                        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                        child: Column(
                          children: [
                            Icon(Icons.checkroom_rounded, size: 40, color: c.faint),
                            const SizedBox(height: 8),
                            Text('衣櫃仲係空嘅', style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
                            const SizedBox(height: 4),
                            Text('撳「＋上傳」影低第一件衫，或者去商城一鍵試裝。', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: c.faint, height: 1.5)),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 搜尋欄
                          TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            decoration: InputDecoration(
                              hintText: '搜尋衫嘅名…',
                              prefixIcon: Icon(Icons.search_rounded, color: c.faint, size: 20),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(Icons.clear_rounded, color: c.faint, size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: c.surface2,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide.none),
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          // 分類篩選chips
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['全部', '上衣', '外套', '褲', '連身裙'].map((t) {
                              final count = t == '全部' ? all.length : all.where((e) => e.type == t).length;
                              return PillButton(
                                label: '$t $count',
                                selected: _filter == t,
                                onTap: () => setState(() => _filter = t),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          if (clothes.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpace.s4),
                              decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                              child: Text('呢個篩選內搵唔到衫～試下換個分類或者清低搜尋。', style: TextStyle(fontSize: 12.5, color: c.faint)),
                            )
                          else
                            GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: clothes.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpace.s3,
                          crossAxisSpacing: AppSpace.s3,
                          childAspectRatio: 0.78,
                        ),
                        itemBuilder: (context, i) {
                          final item = clothes[i];
                          return _ClothCard(
                            item: item,
                            onTryOn: () {
                              context.read<AppState>().setPendingGarment(item);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('「${item.name}」已帶入試裝頁')));
                            },
                            onDelete: () => _confirmDelete(item),
                          );
                        },
                      ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpace.s4),
              SectionCard(
                title: '試裝記錄（${records.length}）',
                child: records.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpace.s4),
                        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                        child: Text('試裝完成後，記錄會自動存喺度。', style: TextStyle(fontSize: 12.5, color: c.faint)),
                      )
                    : Column(
                        children: records
                            .take(8)
                            .map((r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.all(AppSpace.s3),
                                    decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: r.imageB64 != null
                                              ? Image.memory(base64Decode(r.imageB64!), width: 40, height: 40, fit: BoxFit.cover)
                                              : Container(
                                                  width: 40,
                                                  height: 40,
                                                  color: r.swatch != null ? Color(r.swatch!) : c.accentSoft,
                                                  child: const Icon(Icons.checkroom_rounded, color: Colors.white, size: 20),
                                                ),
                                        ),
                                        const SizedBox(width: AppSpace.s3),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(r.garmentName, style: TextStyle(fontWeight: FontWeight.w800, color: c.text, fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                                              Text('${r.date.month}/${r.date.day} · ${r.garmentType}', style: TextStyle(fontSize: 11.5, color: c.faint)),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(10)),
                                          child: Text('建議 ${r.size}', style: TextStyle(fontSize: 11, color: c.accent, fontWeight: FontWeight.w800)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
              ),
              const SizedBox(height: AppSpace.s3),
              Row(
                children: [
                  Icon(Icons.lock_rounded, size: 13, color: c.faint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('衣櫃資料只存喺你部機（本機儲存），唔會上傳去任何伺服器。', style: TextStyle(fontSize: 11.5, color: c.faint)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color textColor;
  const _StatItem({required this.label, required this.value, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11.5, color: textColor.withValues(alpha: 0.7), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  final Color color;
  const _StatDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 30, color: color);
  }
}

class _ClothCard extends StatelessWidget {
  final ClothingItem item;
  final VoidCallback onTryOn;
  final VoidCallback onDelete;
  const _ClothCard({required this.item, required this.onTryOn, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(color: c.surfaceSolid, borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: c.border)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                item.imageB64 != null
                    ? Image.memory(base64Decode(item.imageB64!), fit: BoxFit.cover)
                    : Container(
                        color: item.swatch != null ? Color(item.swatch!) : c.accentSoft,
                        child: const Center(child: Icon(Icons.checkroom_rounded, color: Colors.white, size: 40)),
                      ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: InkWell(
                    onTap: onDelete,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 15),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(9)),
                    child: Text(item.type, style: TextStyle(fontSize: 10, color: c.accent, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.accent,
                      side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                      backgroundColor: c.accentSoft,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                    ),
                    onPressed: onTryOn,
                    child: const Text('試裝', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
