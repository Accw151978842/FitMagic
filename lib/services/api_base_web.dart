import 'dart:js_interop';

@JS('fmApiBase')
external JSString? get _jsApiBase;

/// Web 平台：讀 index.html 注入嘅 window.fmApiBase。
/// deploy 之後佢會係 proxy 路徑；未替換（本機測試）就用 localhost。
String getApiBase() {
  final v = _jsApiBase?.toDart;
  if (v == null || v.isEmpty || v.startsWith('__')) {
    return 'http://localhost:8123';
  }
  // 可能係相對路徑（例如 port/8123），用當前頁面 URL 解析成絕對路徑
  return Uri.base.resolve(v).toString();
}
