import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../history/domain/play_source.dart';
import '../../../player/data/playback_providers.dart';
import '../../data/library_providers.dart';
import '../../data/source/folder_choices.dart';
import '../../data/source/scan_providers.dart';
import '../../domain/folder_rules.dart';
import '../../domain/folder_tree.dart';
import '../../domain/track.dart';
import '../studio/studio_folders_view.dart';
import 'collection_player.dart';
import 'folders_parts.dart';
import 'library_parts.dart';

// Folders' wiring (S-24, Studio only; WI-045): where in the tree it is,
// what it reads, where taps go. `studio/studio_folders_view.dart` draws it.

/// Folders (S-24), opened below the tab at [base] (`/x/library`), where
/// Track options go too.
///
/// It starts at the volumes ("Folders"), or inside the one volume when the
/// phone has only one. Opening a folder moves down in place; Back (the top
/// bar's and the system's) moves up one folder, and leaves the screen at
/// the first level. [initialPath] opens a folder straight away.
class FoldersPage extends ConsumerStatefulWidget {
  const FoldersPage({super.key, required this.base, this.initialPath});

  final String base;
  final String? initialPath;

  @override
  ConsumerState<FoldersPage> createState() => _FoldersPageState();
}

class _FoldersPageState extends ConsumerState<FoldersPage> {
  /// The folder shown; null: the first level (the volumes, or the one
  /// volume's top folder).
  String? _path;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _path = widget.initialPath;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roots = ref.watch(folderRootsProvider);
    final rules = ref.watch(folderChoicesProvider);
    final rootList = roots.value ?? const <FolderRoot>[];
    final excludedVolumes = rules.excludedChildrenOf(null);

    // One volume and none left out: start inside it.
    final soleRoot = rootList.length == 1 && excludedVolumes.isEmpty
        ? rootList.single.folder.path
        : null;
    final path = _path ?? soleRoot;
    final atStart = _path == null || _path == soleRoot;

    void goUp() {
      final current = _path;
      if (current == null) return;
      final slash = current.lastIndexOf('/');
      setState(() => _path = slash < 0 ? null : current.substring(0, slash));
    }

    void back() => atStart ? context.pop() : goUp();

    final actions = FoldersActions(
      onBack: back,
      onScan: _scanning ? null : () => unawaited(_scan()),
      onPlay: path == null || rules.isExcluded(path)
          ? null
          : () => unawaited(_play(path)),
      onInclude: path == null
          ? null
          : (include) => unawaited(_setIncluded(path, include, l10n)),
    );

    final FoldersViewData data;
    if (path == null) {
      data = _volumesData(rootList, rules, roots.isLoading, l10n);
    } else {
      data = _folderData(path, rootList, rules, l10n);
    }

    return PopScope(
      canPop: atStart,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goUp();
      },
      child: StudioFoldersView(data: data, actions: actions),
    );
  }

  // The first level with several volumes (or one left out): one row each.
  FoldersViewData _volumesData(
    List<FolderRoot> roots,
    FolderRules rules,
    bool loading,
    AppLocalizations l10n,
  ) {
    final entries = <FoldersEntry>[
      for (final root in roots)
        FoldersFolderEntry(
          title: storageVolumeName(root.volume, l10n),
          subtitle: rules.isExcluded(root.folder.path)
              ? l10n.foldersLeftOut
              : folderRowDetails(root.folder, l10n),
          onTap: () => _open(root.folder.path),
        ),
      for (final id in rules.excludedChildrenOf(null))
        if (!roots.any((root) => root.folder.path == id))
          FoldersFolderEntry(
            title: storageVolumeName(_volumeOf(id, roots), l10n),
            subtitle: l10n.foldersLeftOut,
            onTap: () => _open(id),
          ),
    ];
    return FoldersViewData(
      title: l10n.libraryFolders,
      entries: entries,
      loading: loading,
      empty: !loading && entries.isEmpty,
    );
  }

  FoldersViewData _folderData(
    String path,
    List<FolderRoot> roots,
    FolderRules rules,
    AppLocalizations l10n,
  ) {
    final volume = _volumeOf(path, roots);
    final segments = path.split('/');
    final crumbs = [storageVolumeName(volume, l10n), ...segments.skip(1)];
    final title = crumbs.last;
    final included = !rules.isExcluded(path);
    if (!included) {
      // Its music is not in the library: nothing to list.
      return FoldersViewData(
        title: title,
        crumbs: crumbs,
        summary: l10n.foldersLeftOut,
        included: false,
      );
    }

    final contents = ref.watch(folderContentsProvider(path));
    final value = contents.value;
    final current = ref.watch(currentTrackProvider)?.id;
    final listed = value?.folders ?? const <FolderNode>[];
    final excludedHere = [
      for (final child in rules.excludedChildrenOf(path))
        if (!listed.any((folder) => folder.path == child)) child,
    ];
    final folders = <FoldersEntry>[
      for (final folder in listed)
        FoldersFolderEntry(
          title: folder.name,
          subtitle: rules.isExcluded(folder.path)
              ? l10n.foldersLeftOut
              : folderRowDetails(folder, l10n),
          onTap: () => _open(folder.path),
        ),
      for (final child in excludedHere)
        FoldersFolderEntry(
          title: child.substring(child.lastIndexOf('/') + 1),
          subtitle: l10n.foldersLeftOut,
          onTap: () => _open(child),
        ),
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final tracks = value?.tracks ?? const <Track>[];
    final files = <FoldersEntry>[
      for (final track in tracks)
        FoldersFileEntry(
          title: track.fileName ?? track.title,
          subtitle: folderFileDetails(track, l10n),
          current: current == track.id.value,
          onTap: () => unawaited(_playFrom(tracks, track)),
          onMore: () => context.push(
            ShellScreens.trackOptions.locationUnder(widget.base, {
              'trackId': track.id.value,
            }),
          ),
        ),
    ];
    return FoldersViewData(
      title: title,
      crumbs: crumbs,
      summary: value == null
          ? null
          : folderSummary(folders.length, tracks.length, l10n),
      entries: [...folders, ...files],
      included: true,
      loading: contents.isLoading,
    );
  }

  StorageVolume _volumeOf(String path, List<FolderRoot> roots) {
    final id = path.split('/').first;
    for (final root in roots) {
      if (root.volume.id == id) return root.volume;
    }
    return StorageVolume.of(id, [
      for (final root in roots)
        if (root.volume.kind == StorageKind.removable) root.volume.id,
      if (id != StorageVolume.internalId) id,
    ]);
  }

  void _open(String path) => setState(() => _path = path);

  Future<void> _play(String path) async {
    final tracks = await ref.read(folderTreeProvider).tracksBelow(path);
    if (!mounted) return;
    await ref.read(collectionPlayerProvider).play(tracks, PlaySource.other);
  }

  Future<void> _playFrom(List<Track> tracks, Track track) => ref
      .read(collectionPlayerProvider)
      .playFrom(tracks, track, PlaySource.other);

  Future<void> _setIncluded(
    String path,
    bool include,
    AppLocalizations l10n,
  ) async {
    final name = folderDisplayName(
      path,
      _volumeOf(path, ref.read(folderRootsProvider).value ?? const []),
      l10n,
    );
    try {
      // Completes once the library is updated (a scan).
      await ref
          .read(folderChoicesProvider.notifier)
          .setIncluded(path, include: include);
    } catch (error) {
      // A store that refuses the rules: the switch stays as it was.
      debugPrint('Folder rule not stored: $error');
      return;
    }
    if (!mounted) return;
    announceLibrary(
      context,
      include
          ? l10n.foldersIncludedAnnouncement(name)
          : l10n.foldersLeftOutAnnouncement(name),
    );
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    try {
      final scanner = await ref.read(libraryScannerProvider.future);
      await scanner.scan().drain<void>();
    } on StateError {
      // A scan already runs: the folder updates when it finishes.
    } catch (error) {
      debugPrint('Folder scan failed: $error');
    }
    if (mounted) setState(() => _scanning = false);
  }
}
