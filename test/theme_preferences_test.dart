import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/theme/theme_provider.dart';

class MemoryPreferences implements PreferenceStore {
  String? value;
  bool fail = false;
  Completer<String?>? pendingRead;
  Completer<void>? pendingWrite;
  final writes = <String>[];
  @override
  Future<String?> readTheme() async =>
      pendingRead == null ? value : await pendingRead!.future;
  @override
  Future<void> writeTheme(String next) async {
    writes.add(next);
    if (pendingWrite != null) await pendingWrite!.future;
    if (fail) throw StateError('storage failure');
    value = next;
  }
}

void main() {
  ProviderContainer container(MemoryPreferences store) => ProviderContainer(
    overrides: [preferenceStoreProvider.overrideWithValue(store)],
  );
  test('Saved dark preference survives a new provider container', () async {
    final store = MemoryPreferences();
    final first = container(store);
    await first.read(themeModeProvider.notifier).select(ThemeMode.dark);
    first.dispose();
    final second = container(store);
    addTearDown(second.dispose);
    await second.read(themeModeProvider.notifier).restore();
    expect(second.read(themeModeProvider), ThemeMode.dark);
  });
  test('Unknown saved preferences fall back to system', () async {
    final store = MemoryPreferences()..value = 'unknown';
    final scope = container(store);
    addTearDown(scope.dispose);
    await scope.read(themeModeProvider.notifier).restore();
    expect(scope.read(themeModeProvider), ThemeMode.system);
  });
  test('A delayed startup read cannot replace a manual selection', () async {
    final store = MemoryPreferences()..pendingRead = Completer<String?>();
    final scope = container(store);
    addTearDown(scope.dispose);
    final controller = scope.read(themeModeProvider.notifier);
    final restore = controller.restore();
    await controller.select(ThemeMode.light);
    store.pendingRead!.complete('dark');
    await restore;
    expect(scope.read(themeModeProvider), ThemeMode.light);
  });
  test('Failed persistence rolls back the selected theme', () async {
    final store = MemoryPreferences()..fail = true;
    final scope = container(store);
    addTearDown(scope.dispose);
    await expectLater(
      scope.read(themeModeProvider.notifier).select(ThemeMode.dark),
      throwsStateError,
    );
    expect(scope.read(themeModeProvider), ThemeMode.system);
  });
  test('Rapid changes write in order and preserve the newest choice', () async {
    final store = MemoryPreferences()..pendingWrite = Completer<void>();
    final scope = container(store);
    addTearDown(scope.dispose);
    final controller = scope.read(themeModeProvider.notifier);
    final dark = controller.select(ThemeMode.dark);
    final light = controller.select(ThemeMode.light);
    await Future<void>.delayed(Duration.zero);
    expect(store.writes, ['dark']);
    store.pendingWrite!.complete();
    await Future.wait([dark, light]);
    expect(store.writes, ['dark', 'light']);
    expect(store.value, 'light');
    expect(scope.read(themeModeProvider), ThemeMode.light);
  });
}
