/// Non-web: Clipboard.setData is authoritative; no fallback needed.
Future<bool> copyTextFallback(String text) async => false;
