import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// 全局狀態：所有資料本機儲存（web = localStorage），唔會上傳去任何伺服器。
class AppState extends ChangeNotifier {
  static const _kBody = 'fm_body';
  static const _kWardrobe = 'fm_wardrobe';
  static const _kTryons = 'fm_tryons';
  static const _kDiary = 'fm_diary';
  static const _kChat = 'fm_chat';
  static const _kBaseImageAt = 'fm_base_image_at';

  SharedPreferences? _prefs;

  BodyProfile body = BodyProfile();
  bool bodyEdited = false; // 用戶有冇真正輸入過自己嘅量度
  List<ClothingItem> wardrobe = [];
  List<TryonRecord> tryons = [];
  Map<String, DiaryEntry> diary = {}; // key: yyyy-MM-dd
  List<ChatMessage> chat = [];
  DateTime? baseImageGeneratedAt; // 真實化底圖最後生成時間

  /// 試裝頁「帶入」嘅衫：由商城/衣櫃set，試裝頁讀完就清
  ClothingItem? pendingGarment;

  /// 畀 Shell 聽嘅換tab請求（0=試裝 1=衣櫃 2=商城 3=日記）
  int? requestedTab;

  bool loaded = false;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    try {
      final bodyRaw = p.getString(_kBody);
      if (bodyRaw != null) {
        body = BodyProfile.fromJson(jsonDecode(bodyRaw) as Map<String, dynamic>);
        bodyEdited = true;
      }
      final wRaw = p.getString(_kWardrobe);
      if (wRaw != null) {
        wardrobe = decodeList(wRaw).map(ClothingItem.fromJson).toList();
      }
      final tRaw = p.getString(_kTryons);
      if (tRaw != null) {
        tryons = decodeList(tRaw).map(TryonRecord.fromJson).toList();
      }
      final dRaw = p.getString(_kDiary);
      if (dRaw != null) {
        diary = {
          for (final e in decodeList(dRaw).map(DiaryEntry.fromJson)) e.dateKey: e,
        };
      }
      final cRaw = p.getString(_kChat);
      if (cRaw != null) {
        chat = decodeList(cRaw).map(ChatMessage.fromJson).toList();
      }
      final baseAt = p.getString(_kBaseImageAt);
      if (baseAt != null) baseImageGeneratedAt = DateTime.tryParse(baseAt);
    } catch (_) {
      // 資料損壞就由頭嚟過，唔好crash
    }
    loaded = true;
    notifyListeners();
  }

  // ---------- 身材 ----------
  void updateBody(BodyProfile b) {
    body = b;
    bodyEdited = true;
    _prefs?.setString(_kBody, jsonEncode(b.toJson()));
    notifyListeners();
  }

  void markBaseImageGenerated() {
    baseImageGeneratedAt = DateTime.now();
    _prefs?.setString(_kBaseImageAt, baseImageGeneratedAt!.toIso8601String());
    notifyListeners();
  }

  // ---------- 衣櫃 ----------
  void addClothing(ClothingItem item) {
    wardrobe.insert(0, item);
    _saveWardrobe();
    notifyListeners();
  }

  void removeClothing(String id) {
    wardrobe.removeWhere((e) => e.id == id);
    _saveWardrobe();
    notifyListeners();
  }

  void _saveWardrobe() {
    try {
      _prefs?.setString(_kWardrobe, encodeList(wardrobe.map((e) => e.toJson()).toList()));
    } catch (_) {
      // localStorage爆咗（相太多）：唔存相住，保留文字資料
      _prefs?.setString(
        _kWardrobe,
        encodeList(wardrobe
            .map((e) => ClothingItem(
                  id: e.id,
                  name: e.name,
                  type: e.type,
                  swatch: e.swatch,
                  source: e.source,
                ).toJson())
            .toList()),
      );
    }
  }

  // ---------- 試裝 ----------
  void addTryon(TryonRecord r) {
    tryons.insert(0, r);
    if (tryons.length > 30) tryons = tryons.sublist(0, 30);
    try {
      _prefs?.setString(_kTryons, encodeList(tryons.map((e) => e.toJson()).toList()));
    } catch (_) {}
    notifyListeners();
  }

  void setPendingGarment(ClothingItem item, {bool jumpToTryon = true}) {
    pendingGarment = item;
    if (jumpToTryon) requestedTab = 0;
    notifyListeners();
  }

  ClothingItem? takePendingGarment() {
    final g = pendingGarment;
    pendingGarment = null;
    return g;
  }

  void clearTabRequest() {
    requestedTab = null;
  }

  void requestTab(int index) {
    requestedTab = index;
    notifyListeners();
  }

  // ---------- 日記 ----------
  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void saveDiary(String key, String text) {
    if (text.trim().isEmpty) {
      diary.remove(key);
    } else {
      diary[key] = DiaryEntry(dateKey: key, text: text.trim());
    }
    _prefs?.setString(_kDiary, encodeList(diary.values.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  // ---------- 湯圓對話 ----------
  void addChat(ChatMessage m) {
    chat.add(m);
    if (chat.length > 60) chat = chat.sublist(chat.length - 60);
    try {
      _prefs?.setString(_kChat, encodeList(chat.map((e) => e.toJson()).toList()));
    } catch (_) {}
    notifyListeners();
  }

  void clearChat() {
    chat = [];
    _prefs?.remove(_kChat);
    notifyListeners();
  }
}
