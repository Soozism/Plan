import 'dart:js_interop';

@JS('document')
external _Document get _document;

extension type _Document(JSObject _) implements JSObject {
  external _Element createElement(String tag);
  external _Element get body;
  external bool execCommand(String command);
}

extension type _Element(JSObject _) implements JSObject {
  external set value(String v);
  external set className(String v);
  external _Style get style;
  external void appendChild(_Element child);
  external void removeChild(_Element child);
  external void select();
  external void setSelectionRange(int start, int end);
}

extension type _Style(JSObject _) implements JSObject {
  external set position(String v);
  external set opacity(String v);
  external set left(String v);
  external set top(String v);
}

/// Legacy copy path that works on plain HTTP (insecure contexts where
/// navigator.clipboard is undefined). Must run in a user gesture.
Future<bool> copyTextFallback(String text) async {
  try {
    final area = _document.createElement('textarea');
    area.value = text;
    area.style.position = 'fixed';
    area.style.opacity = '0';
    area.style.left = '0';
    area.style.top = '0';
    _document.body.appendChild(area);
    area.select();
    area.setSelectionRange(0, text.length);
    final ok = _document.execCommand('copy');
    _document.body.removeChild(area);
    return ok;
  } catch (_) {
    return false;
  }
}
