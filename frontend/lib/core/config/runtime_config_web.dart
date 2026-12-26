import 'dart:js_interop';

@JS('__PLAN_API_BASE_URL__')
external JSString? get _apiBaseUrl;

String? runtimeApiBaseUrl() {
  final value = _apiBaseUrl?.toDart.trim();
  return (value == null || value.isEmpty) ? null : value;
}
