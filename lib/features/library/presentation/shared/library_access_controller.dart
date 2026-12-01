import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/source/library_scanner.dart';
import '../../data/source/music_source.dart';
import '../../data/source/scan_providers.dart';

part 'library_access_controller.g.dart';

// The empty Library's one action on Android (S-72; WI-033 session 3): with
// access to the phone's music, scan it again; without, ask for access, and
// once Android no longer asks, open the app's settings. The first-run Music
// access screen (S-03, `lib/app/first_run/`) does the same before the
// Library exists; features do not import `lib/app/`, so the Library drives
// the library feature's own scanner and source.

/// Where the empty Library stands with access to the phone's music.
enum LibraryAccessStep {
  /// Access is being checked (nothing to do yet).
  checking,

  /// No access ([MusicAccess.denied] or [MusicAccess.revoked]): "Allow
  /// access" asks for it.
  noAccess,

  /// Asked here and refused: Android no longer shows its question, so the
  /// action is "Open settings"; coming back re-checks.
  refused,

  /// The music can be read: "Scan this phone" scans again.
  ready,

  /// A scan runs; the Library fills as it writes.
  scanning,
}

/// The empty Library's access state and actions. Kept while the empty
/// Library shows; a scan it started runs to its end even when the Library
/// fills and the block goes.
@riverpod
class LibraryAccessController extends _$LibraryAccessController {
  @override
  LibraryAccessStep build() {
    // Not while the provider builds.
    scheduleMicrotask(() => unawaited(recheck()));
    return LibraryAccessStep.checking;
  }

  /// Checks access again without asking (on build, and when the app comes
  /// back, e.g. from the settings). Access that came back after a refusal
  /// starts a scan, as the first-run screen does.
  Future<void> recheck() async {
    if (state == LibraryAccessStep.scanning) return;
    final scanner = await ref.read(libraryScannerProvider.future);
    final access = await scanner.checkAccess();
    if (!ref.mounted || state == LibraryAccessStep.scanning) return;
    final before = state;
    if (!access.canRead) {
      state = before == LibraryAccessStep.refused
          ? LibraryAccessStep.refused
          : LibraryAccessStep.noAccess;
    } else if (before == LibraryAccessStep.refused ||
        before == LibraryAccessStep.noAccess) {
      await _scan(scanner);
    } else {
      state = LibraryAccessStep.ready;
    }
  }

  /// "Allow access": asks Android, then scans, or shows "Open settings".
  Future<void> allow() async {
    if (state != LibraryAccessStep.noAccess) return;
    final scanner = await ref.read(libraryScannerProvider.future);
    final access = await scanner.requestAccess();
    if (!ref.mounted) return;
    if (access.canRead) {
      await _scan(scanner);
    } else {
      state = LibraryAccessStep.refused;
    }
  }

  /// "Open settings" after a refusal; the answer arrives through
  /// [recheck] when the app comes back.
  Future<void> openSettings() =>
      ref.read(musicSourceProvider).openSettings().then((_) {});

  /// "Scan this phone": reads every item again.
  Future<void> scan() async {
    if (state != LibraryAccessStep.ready) return;
    await _scan(await ref.read(libraryScannerProvider.future));
  }

  Future<void> _scan(LibraryScanner scanner) async {
    state = LibraryAccessStep.scanning;
    try {
      await scanner.scan(full: true).drain<void>();
    } on StateError {
      // Another scan runs (start-up's rescan): its tracks reach the Library
      // through the watched lists all the same.
    } catch (error) {
      // A source failure: the button comes back to try again.
      debugPrint('Library scan failed: $error');
    }
    if (ref.mounted) state = LibraryAccessStep.ready;
  }
}
