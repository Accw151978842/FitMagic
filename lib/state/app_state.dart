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
  static const _kBaseImg = 'fm_base_img';
  static const _kSkin = 'fm_skin';
  static const _kHair = 'fm_hair';
  static const _kDark = 'fm_dark';
  static const _kOnboarded = 'fm_onboarded';
  static const _kLikes = 'fm_likes';

  SharedPreferences? _prefs;

  BodyProfile body = BodyProfile();
  bool bodyEdited = false; // 用戶有冇真正輸入過自己嘅量度
  List<ClothingItem> wardrobe = [];
  List<TryonRecord> tryons = [];
  Map<String, DiaryEntry> diary = {}; // key: yyyy-MM-dd
  List<ChatMessage> chat = [];
  DateTime? baseImageGeneratedAt; // 真實化底圖最後生成時間
  String? baseImageB64; // AI 生成嘅擬真底圖（JPEG base64，本機儲存）

  /// 虛擬人外觀：膚色 index (0-4) 同 髮型 index (0=短髮 1=長髮 2=丸子頭)
  int skinTone = 1;
  int hairStyle = 0;

  /// 深色模式（持久化）
  bool isDark = false;

  /// 新手引導有冇睇過
  bool onboarded = false;

  /// 湯圓記住嘅喜好（用戶同湯圓講「鐘意…」時學低）
  List<String> likes = [];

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
      baseImageB64 = p.getString(_kBaseImg);
      skinTone = p.getInt(_kSkin) ?? 1;
      hairStyle = p.getInt(_kHair) ?? 0;
      isDark = p.getBool(_kDark) ?? false;
      onboarded = p.getBool(_kOnboarded) ?? false;
      final likesRaw = p.getStringList(_kLikes);
      if (likesRaw != null) likes = likesRaw;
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

  void markBaseImageGenerated({String? imageB64}) {
    baseImageGeneratedAt = DateTime.now();
    _prefs?.setString(_kBaseImageAt, baseImageGeneratedAt!.toIso8601String());
    if (imageB64 != null) {
      baseImageB64 = imageB64;
      try {
        _prefs?.setString(_kBaseImg, imageB64);
      } catch (_) {
        // localStorage爆咗：底圖只保留喺記憶體，reload會冇
      }
    }
    notifyListeners();
  }

  // ---------- 外觀／主題／引導 ----------
  void setAppearance({int? skin, int? hair}) {
    if (skin != null) skinTone = skin;
    if (hair != null) hairStyle = hair;
    _prefs?.setInt(_kSkin, skinTone);
    _prefs?.setInt(_kHair, hairStyle);
    notifyListeners();
  }

  void toggleDark() {
    isDark = !isDark;
    _prefs?.setBool(_kDark, isDark);
    notifyListeners();
  }

  void markOnboarded() {
    onboarded = true;
    _prefs?.setBool(_kOnboarded, true);
    notifyListeners();
  }

  void addLike(String thing) {
    final t = thing.trim();
    if (t.isEmpty || likes.contains(t)) return;
    likes.add(t);
    if (likes.length > 10) likes = likes.sublist(likes.length - 10);
    _prefs?.setStringList(_kLikes, likes);
    notifyListeners();
  }

  // ---------- 穿搭統計 ----------
  /// 試得最多嘅衣服類型，冇記錄回 null
  String? get mostTriedType {
    if (tryons.isEmpty) return null;
    final count = <String, int>{};
    for (final t in tryons) {
      count[t.garmentType] = (count[t.garmentType] ?? 0) + 1;
    }
    final sorted = count.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  /// 試得最多嘅單件衣服名
  String? get mostTriedGarment {
    if (tryons.isEmpty) return null;
    final count = <String, int>{};
    for (final t in tryons) {
      count[t.garmentName] = (count[t.garmentName] ?? 0) + 1;
    }
    final sorted = count.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.value > 1 ? sorted.first.key : null;
  }

  /// 今個月試裝次數
  int get tryonsThisMonth {
    final now = DateTime.now();
    return tryons.where((t) => t.date.year == now.year && t.date.month == now.month).length;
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

  void saveDiary(String key, String text, {String? mood, String? imageB64}) {
    if (text.trim().isEmpty && mood == null && imageB64 == null) {
      diary.remove(key);
    } else {
      diary[key] = DiaryEntry(dateKey: key, text: text.trim(), mood: mood, imageB64: imageB64);
    }
    try {
      _prefs?.setString(_kDiary, encodeList(diary.values.map((e) => e.toJson()).toList()));
    } catch (_) {
      // 儲存爆咗：唔存相，保留文字同心情
      diary[key] = DiaryEntry(dateKey: key, text: text.trim(), mood: mood);
      _prefs?.setString(_kDiary, encodeList(diary.values.map((e) => e.toJson()).toList()));
    }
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
