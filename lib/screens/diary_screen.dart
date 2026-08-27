import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

/// 日記頁：本機持久化、同試裝記錄聯動（當日試過嘅衫會顯示喺日記入面）。
class DiaryScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const DiaryScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int? _selectedDay = DateTime.now().day;
  final _imgPicker = ImagePicker();

  static const _weekdays = ['日', '一', '二', '三', '四', '五', '六'];
  static const _moods = ['😊', '😎', '🥰', '😴', '😢'];

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  String _keyFor(int day) => AppState.dateKey(DateTime(_month.year, _month.month, day));

  void _openDaySheet(int day) {
    setState(() => _selectedDay = day);
    final s = context.read<AppState>();
    final key = _keyFor(day);
    final existing = s.diary[key];
    final controller = TextEditingController(text: existing?.text ?? '');
    String? mood = existing?.mood;
    String? imgB64 = existing?.imageB64;
    final dayDate = DateTime(_month.year, _month.month, day);
    final dayTryons = s.tryons
        .where((t) => t.date.year == dayDate.year && t.date.month == dayDate.month && t.date.day == dayDate.day)
        .toList();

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
                Text('${_month.year} 年 ${_month.month} 月 $day 日', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
                const SizedBox(height: AppSpace.s2),
                Text('記低今日著咩、去咩場合', style: TextStyle(fontSize: 13, color: c.muted)),
                if (dayTryons.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s3),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.s3),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('👗 呢日試過嘅衫', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.accent)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: dayTryons
                              .take(4)
                              .map((t) => Chip(
                                    avatar: t.imageB64 != null
                                        ? CircleAvatar(backgroundImage: MemoryImage(base64Decode(t.imageB64!)))
                                        : CircleAvatar(backgroundColor: t.swatch != null ? Color(t.swatch!) : c.accent, child: const Icon(Icons.checkroom, size: 12, color: Colors.white)),
                                    label: Text('${t.garmentName}（${t.size}）', style: const TextStyle(fontSize: 11)),
                                    backgroundColor: c.surfaceSolid,
                                    side: BorderSide(color: c.border),
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                // 心情標記
                Row(
                  children: [
                    Text('今日心情：', style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 6),
                    ..._moods.map((m) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () => setSheet(() => mood = mood == m ? null : m),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: mood == m ? c.accentSoft : Colors.transparent,
                                shape: BoxShape.circle,
                                border: mood == m ? Border.all(color: c.accent, width: 1.5) : Border.all(color: Colors.transparent, width: 1.5),
                              ),
                              child: Text(m, style: const TextStyle(fontSize: 20)),
                            ),
                          ),
                        )),
                  ],
                ),
                const SizedBox(height: AppSpace.s3),
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: '例如：今日著咗條牛仔褲配白Tee去咗睇戲…',
                    filled: true,
                    fillColor: c.surface2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                // 相片（可選）
                Row(
                  children: [
                    if (imgB64 != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image.memory(base64Decode(imgB64!), width: 52, height: 52, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: AppSpace.s2),
                    ],
                    PillButton(
                      label: imgB64 == null ? '＋加張相' : '換相',
                      icon: Icons.add_photo_alternate_rounded,
                      onTap: () async {
                        try {
                          final f = await _imgPicker.pickImage(source: ImageSource.gallery, maxWidth: 480, imageQuality: 55);
                          if (f == null) return;
                          final bytes = await f.readAsBytes();
                          setSheet(() => imgB64 = base64Encode(bytes));
                        } catch (_) {}
                      },
                    ),
                    if (imgB64 != null) ...[
                      const SizedBox(width: 6),
                      PillButton(label: '移除', onTap: () => setSheet(() => imgB64 = null)),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.s4),
                PrimaryButton(
                  label: '儲存日記',
                  icon: Icons.save_rounded,
                  onTap: () {
                    s.saveDiary(key, controller.text, mood: mood, imageB64: imgB64);
                    Navigator.of(sheetCtx).pop();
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<AppState>();
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7; // 0=Sun

    // 最近日記：跨月排序（新→舊）
    final recent = s.diary.values.toList()..sort((a, b) => b.dateKey.compareTo(a.dateKey));

    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        AppHeader(
          title: '日記',
          subtitle: '記低每日著咩、去咩場合',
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
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(onPressed: () => _changeMonth(-1), icon: Icon(Icons.chevron_left_rounded, color: c.muted)),
                        Expanded(
                          child: Text(
                            '${_month.year} 年 ${_month.month} 月',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text),
                          ),
                        ),
                        IconButton(onPressed: () => _changeMonth(1), icon: Icon(Icons.chevron_right_rounded, color: c.muted)),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Row(
                      children: _weekdays
                          .map((w) => Expanded(child: Center(child: Text(w, style: TextStyle(fontSize: 12, color: c.faint)))))
                          .toList(),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: daysInMonth + firstWeekday,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
                      itemBuilder: (context, i) {
                        if (i < firstWeekday) return const SizedBox();
                        final day = i - firstWeekday + 1;
                        final selected = day == _selectedDay;
                        final entry = s.diary[_keyFor(day)];
                        final hasEntry = entry != null;
                        final now = DateTime.now();
                        final isToday = now.year == _month.year && now.month == _month.month && now.day == day;
                        return InkWell(
                          onTap: () => _openDaySheet(day),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: hasEntry ? c.accentSoft : c.surface2,
                              borderRadius: BorderRadius.circular(12),
                              border: selected
                                  ? Border.all(color: c.accent, width: 1.5)
                                  : (isToday ? Border.all(color: c.accent.withValues(alpha: 0.4)) : null),
                            ),
                            child: Center(
                              child: entry?.mood != null
                                  ? Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(entry!.mood!, style: const TextStyle(fontSize: 13)),
                                        Text('$day', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: selected ? c.accent : c.faint)),
                                      ],
                                    )
                                  : Text(
                                      '$day',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: selected || isToday ? FontWeight.w800 : FontWeight.w600,
                                        color: selected ? c.accent : c.text,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Row(
                        children: [
                          Text('＊ ', style: TextStyle(color: c.faint)),
                          Expanded(
                            child: Text('撳任何一日就可以寫低今日著咗咩、去咗咩場合。日記會存喺你部機。', style: TextStyle(fontSize: 12, color: c.faint)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              SectionCard(
                title: '最近嘅日記（${recent.length}）',
                child: recent.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(AppSpace.s5),
                        width: double.infinity,
                        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                        child: Column(
                          children: [
                            Text('仲未有日記', style: TextStyle(fontWeight: FontWeight.w800, color: c.text)),
                            const SizedBox(height: 6),
                            Text(
                              '撳一下月曆上面嘅日子，記低今日著咩、去咩場合。日子一多，湯圓就更識你嘅風格。',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, color: c.faint, height: 1.5),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: recent
                            .take(10)
                            .map((e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.all(AppSpace.s3),
                                    decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                                    child: Row(
                                      children: [
                                        Text(_fmtKey(e.dateKey), style: TextStyle(fontWeight: FontWeight.w800, color: c.accent)),
                                        if (e.mood != null) ...[
                                          const SizedBox(width: 4),
                                          Text(e.mood!, style: const TextStyle(fontSize: 15)),
                                        ],
                                        const SizedBox(width: AppSpace.s3),
                                        Expanded(child: Text(e.text, style: TextStyle(color: c.text), maxLines: 2, overflow: TextOverflow.ellipsis)),
                                        if (e.imageB64 != null) ...[
                                          const SizedBox(width: AppSpace.s2),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.memory(base64Decode(e.imageB64!), width: 38, height: 38, fit: BoxFit.cover),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _fmtKey(String key) {
    final parts = key.split('-');
    return '${int.parse(parts[1])}/${int.parse(parts[2])}';
  }
}
