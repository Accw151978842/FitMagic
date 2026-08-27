/// API base URL：web 版由 index.html 嘅 window.fmApiBase 讀
/// （deploy 時 __PORT_8123__ 會被換成真實 proxy 路徑），
/// 其他平台用 localhost。
export 'api_base_stub.dart' if (dart.library.js_interop) 'api_base_web.dart';
