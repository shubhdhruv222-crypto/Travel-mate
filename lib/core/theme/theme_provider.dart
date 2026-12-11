import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferenceStore {
  Future<String?> readTheme();
  Future<void> writeTheme(String value);
}

class DevicePreferenceStore implements PreferenceStore {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  @override
  Future<String?> readTheme() => _preferences.getString('travelmate.theme');
  @override
  Future<void> writeTheme(String value) =>
      _preferences.setString('travelmate.theme', value);
}

final preferenceStoreProvider = Provider<PreferenceStore>(
  (ref) => DevicePreferenceStore(),
);
final themeModeProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);

class ThemeController extends Notifier<ThemeMode> {
  bool _alive = true;
  int _revision = 0;
  ThemeMode _persisted = ThemeMode.system;
  Future<void> _writes = Future.value();
  @override
  ThemeMode build() {
    ref.onDispose(() => _alive = false);
    return ThemeMode.system;
  }

  Future<void> restore() async {
    final revision = _revision;
    try {
      final saved = await ref.read(preferenceStoreProvider).readTheme();
      if (_alive && revision == _revision) {
        state =
            ThemeMode.values.where((v) => v.name == saved).firstOrNull ??
            ThemeMode.system;
        _persisted = state;
      }
    } catch (_) {
      // Storage failure must not prevent Firebase or the app from starting.
    }
  }

  Future<void> select(ThemeMode value) async {
    if (state == value) return;
    final revision = ++_revision;
    state = value;
    try {
      final write = _writes.then(
        (_) => ref.read(preferenceStoreProvider).writeTheme(value.name),
      );
      _writes = write.catchError((Object _) {});
      await write;
      _persisted = value;
    } catch (_) {
      if (_alive && revision == _revision) {
        state = _persisted;
      }
      rethrow;
    }
  }
}
