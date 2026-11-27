import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'session.dart';

/// Keeps the logged-in driver in memory and on disk.
abstract interface class SessionStore {
  Session? get current;
  Future<void> load();
  Future<void> save(Session session);
  Future<void> clear();
}

/// Persists the session with `shared_preferences`.
class SharedPrefsSessionStore implements SessionStore {
  static const _key = 'findrive.session';

  Session? _current;

  @override
  Session? get current => _current;

  @override
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    _current = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> save(Session session) async {
    _current = session;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(session.toJson()));
  }

  @override
  Future<void> clear() async {
    _current = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

/// Session kept only in memory; used by tests.
class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([this._current]);

  Session? _current;

  @override
  Session? get current => _current;

  @override
  Future<void> load() async {}

  @override
  Future<void> save(Session session) async => _current = session;

  @override
  Future<void> clear() async => _current = null;
}
