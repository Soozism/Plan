import 'package:flutter/services.dart';

import 'clipboard_stub.dart'
    if (dart.library.js_interop) 'clipboard_web.dart' as platform;

/// Copies [text] and reports whether it actually landed.
///
/// Flutter web's Clipboard.setData relies on the async Clipboard API,
/// which browsers only expose in secure contexts (HTTPS/localhost).
/// On plain HTTP it silently does nothing — the token-copy bug.
/// Fallback: legacy textarea + execCommand('copy'), which works on
/// HTTP when triggered from a user gesture.
Future<bool> copyText(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    final back = await Clipboard.getData(Clipboard.kTextPlain);
    if (back?.text == text) return true;
  } catch (_) {
    // fall through to platform fallback
  }
  return platform.copyTextFallback(text);
}
