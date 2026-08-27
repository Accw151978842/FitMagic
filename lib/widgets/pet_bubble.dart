import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../models/models.dart';
import '../state/app_state.dart';
import '../state/pet_brain.dart';
import '../theme/app_theme.dart';
import 'tongyuen_avatar.dart';

/// 全域湯圓懸浮球：可拖曳（限畫面內），輕按開啟對話面板。
/// 對話記錄本機儲存；回覆由本機規則引擎（PetBrain）根據你嘅真實資料生成；
/// 支援語音輸入（廣東話，用瀏覽器／系統語音辨識）。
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

/// 三點「輸入緊」動畫：三粒點依次彈起
class _TypingDots extends StatefulWidget {
  final Color color;
  const _TypingDots({required this.color});

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // 每粒點相差 0.2 相位，用 sine 曲線上下彈
            final t = (_ctrl.value - i * 0.2) % 1.0;
            final up = t < 0.5 ? t * 2 : (1 - t) * 2; // 0→1→0
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: Transform.translate(
                offset: Offset(0, -4 * up),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.45 + 0.55 * up),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _PetChatSheet extends StatefulWidget {
  const _PetChatSheet();

  @override
  State<_PetChatSheet> createState() => _PetChatSheetState();
}

class _PetChatSheetState extends State<_PetChatSheet> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _speech = stt.SpeechToText();
  bool _listening = false;
  bool _petTyping = false;

  static const _quickReplies = ['今日著乜好？', '今日天氣適合著乜？', '我係咩體型？', '著咩碼？'];

  @override
  void initState() {
    super.initState();
    // 開場白：如果冇歷史對話，湯圓按你嘅資料打招呼
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = context.read<AppState>();
      if (s.chat.isEmpty) {
        s.addChat(ChatMessage(PetBrain.opening(s)));
      }
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || _petTyping) return;
    final s = context.read<AppState>();
    s.addChat(ChatMessage(text.trim(), fromPet: false));
    _controller.clear();
    setState(() => _petTyping = true);
    _scrollToEnd();

    // 模擬「諗緊」嘅小延遲，似真啲
    await Future.delayed(Duration(milliseconds: 450 + text.length * 12));
    if (!mounted) return;
    s.addChat(ChatMessage(PetBrain.reply(text, s)));
    setState(() => _petTyping = false);
    _scrollToEnd();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    bool ok = false;
    try {
      ok = await _speech.initialize(
        onStatus: (st) {
          if (st == 'done' || st == 'notListening') {
            if (mounted) setState(() => _listening = false);
          }
        },
        onError: (e) {
          if (mounted) {
            setState(() => _listening = false);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('語音辨識出錯：${e.errorMsg}')));
          }
        },
      );
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('呢個瀏覽器／裝置唔支援語音輸入，請直接打字。（Chrome / Safari 支援）')),
      );
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(partialResults: true, localeId: 'zh-HK'),
      onResult: (r) {
        if (!mounted) return;
        _controller.text = r.recognizedWords;
        if (r.finalResult) {
          setState(() => _listening = false);
          if (r.recognizedWords.trim().isNotEmpty) _send(r.recognizedWords);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<AppState>();
    final messages = s.chat;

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
                          Text(_petTyping ? '輸入緊…' : '你嘅時尚小夥伴 · 對話只存喺你部機', style: TextStyle(fontSize: 12.5, color: c.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '清除對話',
                      onPressed: () {
                        s.clearChat();
                        s.addChat(ChatMessage(PetBrain.opening(s)));
                      },
                      icon: Icon(Icons.delete_sweep_rounded, color: c.faint, size: 22),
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
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(AppSpace.s5),
                  itemCount: messages.length + (_petTyping ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == messages.length) {
                      // 輸入緊指示：三點彈跳動畫
                      return Row(
                        children: [
                          const Padding(padding: EdgeInsets.only(right: 8), child: TongYuenAvatar(size: 30)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(AppRadius.md)),
                            child: _TypingDots(color: c.muted),
                          ),
                        ],
                      );
                    }
                    final m = messages[i];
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
                    InkWell(
                      onTap: _toggleMic,
                      borderRadius: BorderRadius.circular(23),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _listening ? c.accent : c.surface2,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                          color: _listening ? Colors.white : c.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: _listening ? '聽緊你講嘢…' : '同湯圓講兩句...',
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
