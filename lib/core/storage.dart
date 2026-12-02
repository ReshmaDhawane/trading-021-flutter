import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small key-value persistence abstraction so stores can be unit-tested
/// with an in-memory implementation.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);
  final SharedPreferences _prefs;

  static Future<PrefsStore> open() async => PrefsStore(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

/// Reads JSON; returns null (instead of crashing) when the value is missing or corrupt.
Future<Object?> readJson(KeyValueStore store, String key) async {
  final raw = await store.read(key);
  if (raw == null) return null;
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}

Future<void> writeJson(KeyValueStore store, String key, Object value) =>
    store.write(key, jsonEncode(value));
