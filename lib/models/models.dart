import 'dart:convert';

/// 身材檔案：全部量度數據 + 由數據真計出嚟嘅指標。
class BodyProfile {
  double heightCm;
  double weightKg;
  double chestCm;
  double waistCm;
  double hipCm;

  BodyProfile({
    this.heightCm = 168,
    this.weightKg = 58,
    this.chestCm = 86,
    this.waistCm = 68,
    this.hipCm = 92,
  });

  /// BMI = 體重(kg) / 身高(m)^2
  double get bmi => weightKg / ((heightCm / 100) * (heightCm / 100));

  /// 腰臀比 WHR
  double get whr => waistCm / hipCm;

  /// 頭身比（用平均頭長 22.5cm 估算）
  double get headRatio => heightCm / 22.5;

  /// 腿長比（腿長約為身高嘅0.47-0.5，用臀圍位置粗略估）
  double get legRatio => (heightCm * 0.47 + (hipCm - 90) * 0.1) / heightCm;

  /// 體型分類：用胸腰臀差異真計
  String get bodyShape {
    final chestHip = (chestCm - hipCm).abs();
    final waistDefinition = ((chestCm + hipCm) / 2) - waistCm;
    if (waistDefinition >= 14 && chestHip <= 8) return '沙漏形';
    if (hipCm - chestCm > 6) return '梨形';
    if (chestCm - hipCm > 6) return '倒三角形';
    if (waistDefinition < 9) return '長方形';
    return '自然形';
  }

  String get bodyShapeAdvice {
    switch (bodyShape) {
      case '沙漏形':
        return '收腰剪裁最有利，避免直筒寬鬆蓋過腰線。';
      case '梨形':
        return 'A字裙、闊腳褲最襯；上身可以揀有肩位設計增加平衡。';
      case '倒三角形':
        return '下身可以揀有份量嘅款式（闊褲、傘裙）平衡肩膀。';
      case '長方形':
        return '用腰帶、束腰款營造腰線，層次穿搭都好啱你。';
      default:
        return '大部分剪裁都啱著，可以放心試多啲唔同風格。';
    }
  }

  String get bmiCategory {
    final b = bmi;
    if (b < 18.5) return '偏瘦';
    if (b < 23) return '標準';
    if (b < 25) return '過重邊緣';
    return '過重';
  }

  /// 真計建議尺碼：按衣服類型用唔同部位對照尺碼表
  String suggestSize(String garmentType) {
    // 香港常見亞洲碼尺碼表（cm）
    double key;
    List<double> bounds;
    switch (garmentType) {
      case '褲':
        key = waistCm;
        bounds = [64, 70, 76, 82, 88]; // XS S M L XL 上限
        break;
      case '連身裙':
        key = (chestCm + waistCm + hipCm) / 3;
        bounds = [76, 82, 88, 94, 100];
        break;
      case '外套':
        key = chestCm + 4; // 外套要留鬆位
        bounds = [84, 90, 96, 102, 108];
        break;
      default: // 上衣
        key = chestCm;
        bounds = [80, 86, 92, 98, 104];
    }
    const sizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
    for (var i = 0; i < bounds.length; i++) {
      if (key <= bounds[i]) return sizes[i];
    }
    return sizes.last;
  }

  Map<String, dynamic> toJson() => {
        'h': heightCm,
        'w': weightKg,
        'c': chestCm,
        'wa': waistCm,
        'hip': hipCm,
      };

  factory BodyProfile.fromJson(Map<String, dynamic> j) => BodyProfile(
        heightCm: (j['h'] as num?)?.toDouble() ?? 168,
        weightKg: (j['w'] as num?)?.toDouble() ?? 58,
        chestCm: (j['c'] as num?)?.toDouble() ?? 86,
        waistCm: (j['wa'] as num?)?.toDouble() ?? 68,
        hipCm: (j['hip'] as num?)?.toDouble() ?? 92,
      );
}

/// 衣櫃入面一件衫（可以帶用戶上傳嘅相，base64存本機）。
class ClothingItem {
  final String id;
  final String name;
  final String type; // 上衣/外套/褲/連身裙
  final String? imageB64; // 用戶上傳嘅相（壓縮後）
  final int? swatch; // 冇相時用色塊（商城帶入）
  final String source; // wardrobe / shop / upload

  ClothingItem({
    required this.id,
    required this.name,
    required this.type,
    this.imageB64,
    this.swatch,
    this.source = 'wardrobe',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'img': imageB64,
        'sw': swatch,
        'src': source,
      };

  factory ClothingItem.fromJson(Map<String, dynamic> j) => ClothingItem(
        id: j['id'] as String,
        name: j['name'] as String,
        type: j['type'] as String? ?? '上衣',
        imageB64: j['img'] as String?,
        swatch: j['sw'] as int?,
        source: j['src'] as String? ?? 'wardrobe',
      );
}

/// 一次試裝記錄。
class TryonRecord {
  final String id;
  final DateTime date;
  final String garmentName;
  final String garmentType;
  final String size;
  final String bodyShape;
  final String? imageB64;
  final int? swatch;
  // 多層試裝：同場搭埋嘅褲（可選）
  final String? bottomName;
  final String? bottomSize;
  final int? bottomSwatch;

  TryonRecord({
    required this.id,
    required this.date,
    required this.garmentName,
    required this.garmentType,
    required this.size,
    required this.bodyShape,
    this.imageB64,
    this.swatch,
    this.bottomName,
    this.bottomSize,
    this.bottomSwatch,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'd': date.toIso8601String(),
        'g': garmentName,
        't': garmentType,
        's': size,
        'b': bodyShape,
        'img': imageB64,
        'sw': swatch,
        'bg': bottomName,
        'bs': bottomSize,
        'bsw': bottomSwatch,
      };

  factory TryonRecord.fromJson(Map<String, dynamic> j) => TryonRecord(
        id: j['id'] as String,
        date: DateTime.parse(j['d'] as String),
        garmentName: j['g'] as String,
        garmentType: j['t'] as String? ?? '上衣',
        size: j['s'] as String? ?? 'M',
        bodyShape: j['b'] as String? ?? '',
        imageB64: j['img'] as String?,
        swatch: j['sw'] as int?,
        bottomName: j['bg'] as String?,
        bottomSize: j['bs'] as String?,
        bottomSwatch: j['bsw'] as int?,
      );
}

/// 日記一則（keyed by yyyy-MM-dd）。支援心情標記同相片。
class DiaryEntry {
  final String dateKey; // yyyy-MM-dd
  String text;
  String? mood; // emoji：😊😎🥰😴😢
  String? imageB64; // 當日穿搭相（壓縮後）

  DiaryEntry({required this.dateKey, required this.text, this.mood, this.imageB64});

  Map<String, dynamic> toJson() => {'k': dateKey, 't': text, 'm': mood, 'img': imageB64};
  factory DiaryEntry.fromJson(Map<String, dynamic> j) => DiaryEntry(
        dateKey: j['k'] as String,
        text: j['t'] as String,
        mood: j['m'] as String?,
        imageB64: j['img'] as String?,
      );
}

/// 湯圓對話一句。
class ChatMessage {
  final String text;
  final bool fromPet;
  final DateTime time;

  ChatMessage(this.text, {this.fromPet = true, DateTime? time}) : time = time ?? DateTime.now();

  Map<String, dynamic> toJson() => {'t': text, 'p': fromPet, 'ts': time.toIso8601String()};
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        j['t'] as String,
        fromPet: j['p'] as bool? ?? true,
        time: DateTime.tryParse(j['ts'] as String? ?? '') ?? DateTime.now(),
      );
}

String encodeList(List<Map<String, dynamic>> list) => jsonEncode(list);
List<Map<String, dynamic>> decodeList(String s) =>
    (jsonDecode(s) as List).cast<Map<String, dynamic>>();
