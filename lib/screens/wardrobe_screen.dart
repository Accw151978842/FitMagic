import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

class WardrobeScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const WardrobeScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  int _tab = 1; // 0 = 我嘅衫, 1 = 試裝記錄

  final _myClothes = ['純棉圓領Tee', '牛仔外套'];
  final _tryonRecords = [
    {'date': '2026-08-07 15:25', 'size': 'M', 'tags': ['上衣', '沙漏形']},
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        AppHeader(
          title: '衣櫃',
          subtitle: '自己嘅衫，同埋試過嘅記錄',
          onAvatarTap: widget.onAvatarTap,
          onThemeToggle: widget.onThemeToggle,
          isDark: widget.isDark,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(child: _SegBtn(label: '我嘅衫', count: _myClothes.length, selected: _tab == 0, onTap: () => setState(() => _tab = 0))),
                    Expanded(child: _SegBtn(label: '試裝記錄', count: _tryonRecords.length, selected: _tab == 1, onTap: () => setState(() => _tab = 1))),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              if (_tab == 0)
                SectionCard(
                  title: '我嘅衫',
                  trailing: PillButton(label: '＋ 上傳', icon: Icons.add_rounded, onTap: () {}),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _myClothes.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpace.s3,
                      crossAxisSpacing: AppSpace.s3,
                      childAspectRatio: 0.85,
                    ),
                    itemBuilder: (context, i) => _ClothTile(name: _myClothes[i]),
                  ),
                )
              else
                SectionCard(
                  title: '試裝記錄',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(20)),
                        child: Text('${_tryonRecords.length} 次', style: TextStyle(fontSize: 11.5, color: c.muted)),
                      ),
                    ],
                  ),
                  child: _tryonRecords.isEmpty
                      ? _EmptyHint(text: '仲未有試裝記錄，去「試裝」試下第一件衫。')
                      : Column(
                          children: _tryonRecords
                              .map((r) => _TryonRecordCard(
                                    date: r['date'] as String,
                                    size: r['size'] as String,
                                    tags: r['tags'] as List<String>,
                                  ))
                              .toList(),
                        ),
                ),
              const SizedBox(height: AppSpace.s3),
              Text(
                '＊ 衣櫃資料只存喺你部機（本機儲存），正式版本會雲端同步。',
                style: TextStyle(fontSize: 11.5, color: c.faint, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegBtn extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const _SegBtn({required this.label, required this.count, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? c.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : c.text)),
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 9,
                backgroundColor: selected ? Colors.white.withValues(alpha: 0.25) : c.surface3,
                child: Text('$count', style: TextStyle(fontSize: 10.5, color: selected ? Colors.white : c.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClothTile extends StatelessWidget {
  final String name;
  const _ClothTile({required this.name});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
      padding: const EdgeInsets.all(AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(child: Icon(Icons.checkroom_rounded, size: 44, color: c.faint)),
          ),
          const SizedBox(height: 6),
          Text(name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _TryonRecordCard extends StatelessWidget {
  final String date;
  final String size;
  final List<String> tags;
  const _TryonRecordCard({required this.date, required this.size, required this.tags});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 170,
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(color: c.surface3, borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Icon(Icons.accessibility_new_rounded, size: 60, color: c.faint),
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Expanded(child: Text(date, style: TextStyle(fontSize: 12, color: c.muted))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(10)),
                child: Text(size, style: TextStyle(fontSize: 11, color: c.accent, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: tags
                .map((t) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: c.surface3, borderRadius: BorderRadius.circular(10)),
                      child: Text(t, style: TextStyle(fontSize: 10.5, color: c.muted)),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint({required this.text});
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s5),
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Text(text, style: TextStyle(color: c.faint), textAlign: TextAlign.center),
    );
  }
}
