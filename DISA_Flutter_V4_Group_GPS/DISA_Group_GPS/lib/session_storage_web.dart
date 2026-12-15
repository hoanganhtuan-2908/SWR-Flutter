import 'dart:convert';
import 'dart:js_interop';

import 'disa_api.dart';

const _storageKey = 'disa_auth_session_v1';

@JS('window.localStorage.getItem')
external String? _getItem(String key);

@JS('window.localStorage.setItem')
external void _setItem(String key, String value);

@JS('window.localStorage.removeItem')
external void _removeItem(String key);

Session? loadSavedSession() {
  try {
    final raw = _getItem(_storageKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    return Session(decoded);
  } on Object {
    return null;
  }
}

void saveSession(Session session) {
  try {
    _setItem(_storageKey, jsonEncode(session.toJson()));
  } on Object {
    // Ignore storage quota or private-mode errors.
  }
}

void clearSavedSession() {
  try {
    _removeItem(_storageKey);
  } on Object {
    // Ignore storage errors.
  }
}
