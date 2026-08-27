import 'dart:math';

import 'app_state.dart';

/// 湯圓嘅本機規則式回覆引擎。
/// 佢識讀用戶嘅真實資料（身材、衣櫃、試裝記錄、日記），畀有根據嘅回覆。
/// 呢個係「漸進增強」設計嘅基礎層：將來接駁 LLM 時直接替換呢層就得。
class PetBrain {
  static final _rng = Random();

  /// 香港季節感：用月份估天氣，回覆穿搭建議用
  static ({String season, String tip}) _season() {
    final m = DateTime.now().month;
    if (m >= 6 && m <= 9) {
      return (season: '夏天', tip: '香港夏天又濕又熱，建議揀薄透氣嘅短袖、棉麻質地，出入冷氣地方帶件薄外套');
    }
    if (m >= 12 || m <= 2) {
      return (season: '冬天', tip: '冬天乾凍，叠穿最實用：內搭+毛衛衣+外套，出門前睇下天氣報告');
    }
    if (m >= 3 && m <= 5) {
      return (season: '春天', tip: '春天怕回南天，早晚溫差大，建議薄長袖或短袖+輕外套嘅組合');
    }
    return (season: '秋天', tip: '秋天最好穿！長袖T、薄外套、牛仔褲點襯都得');
  }

  static String reply(String input, AppState s) {
    final t = input.trim().toLowerCase();
    final body = s.body;
    final hasBody = s.bodyEdited;
    final w = s.wardrobe;

    // ---------- 記住喜好：「我鍾意…」 ----------
    if (_hit(t, ['鍾意', '钟意', '喜歡', '喜欢', '最愛', 'i like'])) {
      final cleaned = input
          .trim()
          .replaceAll(RegExp('^(我好?|好)?(鍾意|钟意|喜歡|喜欢|最愛|i like)\\s*'), '')
          .trim();
      if (cleaned.isNotEmpty && cleaned.length <= 20) {
        s.addLike(cleaned);
        final extra = s.likes.length > 1 ? '我已經記住你 ${s.likes.length} 個喜好喇～' : '';
        return '記住咗！你鍾意「$cleaned」🍡 之後幫你諗配搭我會考慮埋呢個喜好。$extra';
      }
      return '你鍾意啲乜呀？話我知多啲，例如「我鍾意寬鬆風」、「鍾意白色」，我會記住㗎！';
    }

    // ---------- 季節/天氣穿搭 ----------
    if (_hit(t, ['天氣', '凍', '熱', '落雨', '季節', '而家著'])) {
      final se = _season();
      final likeTip = s.likes.isNotEmpty ? '記住你鍾意${s.likes.first}，揀衫時可以考慮埋～' : '';
      return '而家係${se.season}～${se.tip}。$likeTip';
    }

    // ---------- 身材/體型 ----------
    if (_hit(t, ['體型', '身型', '身材', 'bmi', '肥', '瘦', '體重'])) {
      if (!hasBody) {
        return '你仲未入自己嘅身材量度呀～撳右上角個頭像入「我」頁，填低身高體重三圍，我就可以幫你分析體型喇。';
      }
      return '根據你嘅量度：你係${body.bodyShape}，BMI ${body.bmi.toStringAsFixed(1)}（${body.bmiCategory}），腰臀比 ${body.whr.toStringAsFixed(2)}。${body.bodyShapeAdvice}';
    }

    // ---------- 尺碼 ----------
    if (_hit(t, ['尺碼', '尺寸', 'size', '著咩碼', '咩碼'])) {
      if (!hasBody) {
        return '想知自己著咩碼，先去「我」頁入低身高體重三圍，之後每件衫我都可以幫你真計建議尺碼～';
      }
      return '照你而家嘅量度：上衣建議 ${body.suggestSize('上衣')}、外套 ${body.suggestSize('外套')}、褲 ${body.suggestSize('褲')}、連身裙 ${body.suggestSize('連身裙')}。試裝頁每件衫都會幫你即場計！';
    }

    // ---------- 今日著乜 ----------
    if (_hit(t, ['著乜', '著咩', '穿咩', '穿搭', '襯', 'outfit', '配搭'])) {
      if (w.isEmpty) {
        return '你個衣櫃仲係空嘅～去「衣櫃」影低幾件衫，我就可以用你真係有嘅衫幫你襯喇。而家可以先去「商城」試下一鍵試裝！';
      }
      final tops = w.where((e) => e.type == '上衣' || e.type == '連身裙').toList();
      final bottoms = w.where((e) => e.type == '褲').toList();
      final outers = w.where((e) => e.type == '外套').toList();
      final parts = <String>[];
      if (tops.isNotEmpty) parts.add('「${tops[_rng.nextInt(tops.length)].name}」');
      if (bottoms.isNotEmpty) parts.add('配「${bottoms[_rng.nextInt(bottoms.length)].name}」');
      if (outers.isNotEmpty && _rng.nextBool()) parts.add('凍嘅話加件「${outers[_rng.nextInt(outers.length)].name}」');
      if (parts.isEmpty) {
        return '你衣櫃有 ${w.length} 件衫：${w.take(3).map((e) => e.name).join('、')}…不如去試裝頁睇下邊件今日最啱？';
      }
      final se = _season();
      final likeTip = s.likes.isNotEmpty ? '（記住你鍾意${s.likes.first}！）' : '';
      final shapeTip = hasBody ? '你係${body.bodyShape}，${body.bodyShapeAdvice}' : se.tip;
      return '而家${se.season}，不如今日試下 ${parts.join('，')}？$likeTip$shapeTip';
    }

    // ---------- 買咩好 ----------
    if (_hit(t, ['買', '購物', 'shopping', '推薦', '新衫'])) {
      final missing = <String>[];
      if (!w.any((e) => e.type == '外套')) missing.add('外套');
      if (!w.any((e) => e.type == '褲')) missing.add('褲');
      if (!w.any((e) => e.type == '上衣')) missing.add('上衣');
      if (missing.isNotEmpty) {
        return '睇返你個衣櫃，仲未有${missing.join('同')}～可以去「商城」睇下，每件都可以一鍵試裝先至買，唔怕買錯碼。';
      }
      return '你衣櫃基本款都幾齊喎！如果想加新意，可以去「商城」試下${hasBody ? '啱${body.bodyShape}嘅' : ''}新款，試裝滿意先買。';
    }

    // ---------- 試裝 ----------
    if (_hit(t, ['試裝', '試衫', 'try', '效果'])) {
      if (s.tryons.isEmpty) {
        return '你仲未試過裝呀～去「試裝」頁揀件衫（可以由衣櫃、商城帶入，或者即場上傳），幾秒就見到上身效果，仲會自動幫你計尺碼。';
      }
      final last = s.tryons.first;
      final statBits = <String>[];
      if (s.tryonsThisMonth > 0) statBits.add('今個月試咗 ${s.tryonsThisMonth} 次');
      if (s.mostTriedType != null) statBits.add('最常試係${s.mostTriedType}');
      if (s.mostTriedGarment != null) statBits.add('「${s.mostTriedGarment}」你試咗好幾次，好似好鍾意喎！');
      final stats = statBits.isNotEmpty ? '${statBits.join('，')}。' : '';
      return '你最近試咗「${last.garmentName}」，建議尺碼 ${last.size}。$stats全部記錄喺衣櫃頁睇得返～';
    }

    // ---------- 日記 ----------
    if (_hit(t, ['日記', '記錄', '尋日', '琴日'])) {
      if (s.diary.isEmpty) {
        return '日記仲係空白～去「日記」頁㩒一日，記低嗰日著咗咩。寫得多，我就愈嚟愈了解你嘅風格！';
      }
      return '你已經寫咗 ${s.diary.length} 篇穿搭日記，好叻呀！繼續記，我會慢慢學識你嘅風格偏好～';
    }

    // ---------- 打招呼 ----------
    if (_hit(t, ['hi', 'hello', '你好', '哈囉', 'hey', '早晨', '午安', '晚安'])) {
      final greets = [
        '哈囉～今日想試咩新look呀？',
        '嗨！我係湯圓，想我幫你襯衫定計尺碼？',
        '你好呀～衣櫃有 ${w.length} 件衫，隨時可以開始試裝！',
      ];
      return greets[_rng.nextInt(greets.length)];
    }

    // ---------- 自我介紹 ----------
    if (_hit(t, ['你係邊個', '你是誰', '介紹', '湯圓', '你識咩'])) {
      return '我係湯圓🍡，你嘅時尚小夥伴！我識：①分析你嘅體型同BMI ②幫每件衫真計建議尺碼 ③用你衣櫃嘅衫諗配搭（仲識睇季節天氣！） ④記住你嘅喜好 ⑤提你寫穿搭日記。你嘅資料全部只存喺你部機，好私隱㗎。';
    }

    // ---------- 多謝 ----------
    if (_hit(t, ['多謝', '唔該', 'thank', '3q'])) {
      return '唔使客氣～隨時搵我傾偈！🍡';
    }

    // ---------- fallback：帶少少狀態感 ----------
    final fallbacks = [
      '呢個我暫時答唔到咁深～不過你可以問我「今日著乜好」、「我係咩體型」或者「著咩碼」！',
      '唔（諗緊）……我最叻係幫你襯衫同計尺碼。試下問「幫我襯下」或者「有咩要買」？',
      if (w.isEmpty) '仲未答到你呢題，不過見你衣櫃仲係空嘅，不如先去影低第一件衫？',
      if (s.tryons.isNotEmpty) '呢題有啲難倒我～不過你上次試「${s.tryons.first.garmentName}」幾好睇喎，想再試多啲？',
    ];
    return fallbacks[_rng.nextInt(fallbacks.length)];
  }

  static bool _hit(String t, List<String> keys) => keys.any(t.contains);

  /// 開場白：根據用戶資料動態生成
  static String opening(AppState s) {
    if (!s.bodyEdited && s.wardrobe.isEmpty) {
      return '嗨～我係湯圓🍡。開始之前，可以撳右上角頭像入「我」頁填低身材量度，再去「衣櫃」影低第一件衫，我就可以幫你襯喇！';
    }
    if (s.wardrobe.isEmpty) {
      return '嗨～我係湯圓。你嘅身材檔案已經有喇（${s.body.bodyShape}）！衣櫃仲係空嘅，去「衣櫃」加返件衫，我就可以幫你配搭～';
    }
    return '歡迎返嚟～你衣櫃有 ${s.wardrobe.length} 件衫${s.tryons.isNotEmpty ? '，試咗 ${s.tryons.length} 次裝' : ''}。今日想著咩feel？';
  }
}
