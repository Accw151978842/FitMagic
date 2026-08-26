import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'tongyuen_avatar.dart';

class ChatMessage {
  final String text;
  final bool fromPet;
  ChatMessage(this.text, {this.fromPet = true});
}

/// 全域湯圓懸浮球：可拖曳（限畫面內），輕按開啟對話面板。
/// 對應 web demo `#petBubble` + 對話 bottom-sheet。
class PetBubble extends StatefulWidget {
  const PetBubble({super.key});

  @override
  State<PetBubble> createState() => _PetBubbleState();
}

class _PetBubbleState extends State<PetBubble> with SingleTickerProviderStateMixin {
  Offset? _pos;
  late AnimationController _bounceCtrl;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _openChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PetChatSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final defaultPos = Offset(screen.width - 76, screen.height - 210);
    final pos = _pos ?? defaultPos;

    return Positioned(
      left: pos.dx.clamp(8.0, screen.width - 68),
      top: pos.dy.clamp(60.0, screen.height - 160),
      child: GestureDetector(
        onPanUpdate: (d) => setState(() => _pos = (_pos ?? defaultPos) + d.delta),
        onTap: _openChat,
        child: AnimatedBuilder(
          animation: _bounceCtrl,
          builder: (context, child) {
            final dy = -3 * _bounceCtrl.value;
            return Transform.translate(offset: Offset(0, dy), child: child);
          },
          child: Container(
            width: 60,
            height: 60,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Theme.of(context).extension<AppColors>()!.surfaceSolid,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6)),
              ],
            ),
            child: const TongYuenAvatar(size: 48),
          ),
        ),
      ),
    );
  }
}

class _PetChatSheet extends StatefulWidget {
  const _PetChatSheet();

  @override
  State<_PetChatSheet> createState() => _PetChatSheetState();
}

class _PetChatSheetState extends State<_PetChatSheet> {
  final List<ChatMessage> _messages = [
    ChatMessage('嗨～我係湯圓。衣櫃仲係空嘅，去「衣櫃」影低第一件衫，我就可以幫你襯喇。'),
  ];
  final _controller = TextEditingController();

  static const _quickReplies = ['今日著乜好？', '幫我襯下呢件', '我係咩體型？', '有咩要買？'];

  void _send(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _messages.add(ChatMessage(text, fromPet: false));
      _messages.add(ChatMessage('好呀，等我諗諗～（呢個係本機示範回覆，正式版會接駁裝置端 AI 模型）'));
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(width: 36, height: 4, decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s5, AppSpace.s4, AppSpace.s5, AppSpace.s3),
                child: Row(
                  children: [
                    const TongYuenAvatar(size: 44),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('湯圓', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.text)),
                          Text('你嘅時尚小夥伴', style: TextStyle(fontSize: 12.5, color: c.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: c.muted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpace.s5),
                  itemCount: _messages.length,
                  itemBuilder: (context, i) {
                    final m = _messages[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s4),
                      child: Row(
                        mainAxisAlignment: m.fromPet ? MainAxisAlignment.start : MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m.fromPet) const Padding(padding: EdgeInsets.only(right: 8), child: TongYuenAvatar(size: 30)),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: m.fromPet ? c.surface2 : c.accent,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: Text(
                                m.text,
                                style: TextStyle(color: m.fromPet ? c.text : Colors.white, fontSize: 14.5, height: 1.4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                child: Wrap(
                  spacing: 8,
                  children: _quickReplies
                      .map((q) => ActionChip(
                            label: Text(q, style: const TextStyle(fontSize: 12.5)),
                            backgroundColor: c.surface2,
                            side: BorderSide(color: c.border),
                            onPressed: () => _send(q),
                          ))
                      .toList(),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s3, AppSpace.s4, AppSpace.s4 + MediaQuery.of(context).viewInsets.bottom),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
                      child: Icon(Icons.mic_none_rounded, color: c.muted),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: '同湯圓講兩句...',
                          filled: true,
                          fillColor: c.surface2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: c.border)),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    InkWell(
                      onTap: () => _send(_controller.text),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(gradient: LinearGradient(colors: [c.accent, c.accent2]), shape: BoxShape.circle),
                        child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
