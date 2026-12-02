import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../settings/data/settings_providers.dart';
import '../../domain/folder_rules.dart';
import 'scan_providers.dart';

part 'folder_choices.g.dart';

// Include / exclude a folder (S-24 Folders; Simple's "Music folders" sheet
// in Settings; WI-045): the rules live in the settings store and the
// library scanner follows them, so a change stores the rules, then updates
// the library with a scan.

/// How long a library update waits before trying again while another scan
/// runs (start-up's, "Scan for new music"); tests shorten it.
@Riverpod(keepAlive: true)
Duration folderUpdateRetryDelay(Ref ref) => const Duration(milliseconds: 500);

/// The stored folder rules, and the action that changes them.
@Riverpod(keepAlive: true)
class FolderChoices extends _$FolderChoices {
  // Tries while another scan runs: about a minute at the default delay.
  static const int _maxAttempts = 120;

  bool _updating = false;
  bool _again = false;

  @override
  FolderRules build() => FolderRules(
    included: ref.watch(includedFoldersSettingProvider),
    excluded: ref.watch(excludedFoldersSettingProvider),
  );

  /// Leaves the folder at [path] (and every folder below it) out of the
  /// library ([include] false) or takes it back in, then updates the
  /// library. Completes when the library is updated. A store that refuses
  /// the rules throws (`SettingsWriteException`) and changes nothing.
  Future<void> setIncluded(String path, {required bool include}) async {
    final before = state;
    final next = before.withFolder(path, include: include);
    if (next == before) return;
    if (!setEquals(next.excluded, before.excluded)) {
      await ref
          .read(excludedFoldersSettingProvider.notifier)
          .set(next.excluded);
    }
    if (!setEquals(next.included, before.included)) {
      await ref
          .read(includedFoldersSettingProvider.notifier)
          .set(next.included);
    }
    await _updateLibrary();
  }

  // One scan at a time from here: a change while one runs asks for one
  // more after it (the running one read the rules when it started).
  Future<void> _updateLibrary() async {
    if (_updating) {
      _again = true;
      return;
    }
    _updating = true;
    try {
      do {
        _again = false;
        await _scanOnce();
      } while (_again && ref.mounted);
    } finally {
      _updating = false;
    }
  }

  Future<void> _scanOnce() async {
    try {
      final scanner = await ref.read(libraryScannerProvider.future);
      for (var attempt = 1; ; attempt++) {
        try {
          await scanner.scan().drain<void>();
          return;
        } on StateError {
          // Another scan runs; it may have read the old rules.
          if (attempt >= _maxAttempts || !ref.mounted) rethrow;
          await Future<void>.delayed(ref.read(folderUpdateRetryDelayProvider));
        }
      }
    } catch (error) {
      // The rules are stored: the next scan (start-up's, "Scan for new
      // music") applies them.
      debugPrint('Library not updated for the folder rules: $error');
    }
  }
}
