import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../playlists/data/smart_playlist_engine.dart';
import '../../../playlists/data/smart_playlist_providers.dart';
import '../../../playlists/domain/playlist.dart';
import '../../../playlists/domain/smart_playlist_rule.dart';
import '../../data/library_providers.dart';
import '../../domain/library_sort.dart';
import '../../domain/media_id.dart';
import '../studio/studio_smart_playlist_view.dart';
import 'library_parts.dart';
import 'playlist_editor.dart';
import 'playlist_editor_page.dart';
import 'smart_playlist_form.dart';
import 'smart_playlist_sheets.dart';

// Smart playlist (S-52; WI-047) as routes, Studio only: `new-smart-playlist`
// below a tab and `playlist/:playlistId/rules` below a smart playlist. The
// rules are edited here and counted live (`smartPlaylistPreviewProvider`);
// nothing is stored until Save.

/// New smart playlist (no [playlistId]) or a smart playlist's rules,
/// opened below [base] (for New: the tab; for the rules: the playlist's own
/// location). Creating goes on to the new playlist (in place of this
/// screen); saving or closing goes back.
class SmartPlaylistPage extends ConsumerStatefulWidget {
  const SmartPlaylistPage({super.key, required this.base, this.playlistId});

  final String base;

  /// The route's id of the playlist whose rules are edited; null for New.
  final String? playlistId;

  @override
  ConsumerState<SmartPlaylistPage> createState() => _SmartPlaylistPageState();
}

class _SmartPlaylistPageState extends ConsumerState<SmartPlaylistPage> {
  final TextEditingController _name = TextEditingController();

  /// The playlist whose rules are edited (null for New, or not read yet).
  Playlist? _playlist;
  SmartDraft? _draft;
  SmartPlaylistResult? _lastResult;
  bool _saving = false;
  String? _error;

  late final int? _id = switch (widget.playlistId) {
    null => null,
    final id => int.tryParse(id),
  };

  bool get _isNew => widget.playlistId == null;

  @override
  void initState() {
    super.initState();
    if (_isNew) _draft = SmartDraft();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Fills the form once from the stored playlist and rule.
  void _fill(Playlist playlist, SmartPlaylistRule? rule) {
    _playlist = playlist;
    _name.text = playlist.name;
    _draft = rule == null ? SmartDraft() : SmartDraft.of(rule);
  }

  void _change(SmartDraft draft) => setState(() {
    _draft = draft;
    _error = null;
  });

  bool get _canSave =>
      !_saving && _draft != null && PlaylistEditing.nameOf(_name.text) != null;

  List<String> _genres() {
    final genres = [...?ref.read(libraryGenresProvider).value]
      ..sort((a, b) {
        final byCount = b.trackCount.compareTo(a.trackCount);
        return byCount != 0 ? byCount : compareText(a.name, b.name);
      });
    return [for (final genre in genres) genre.name];
  }

  DateTime _now() => ref.read(smartPlaylistClockProvider)();

  Future<void> _sheet(WidgetBuilder builder) =>
      showLibrarySheet(context, builder);

  /// A list of choices; [onChoose] runs with the sheet closed.
  Future<void> _choose<T>({
    required String title,
    required List<SmartChoice<T>> choices,
    required T? selected,
    required ValueChanged<T> onChoose,
  }) => _sheet(
    (sheet) => SmartChoiceSheet<T>(
      title: title,
      choices: choices,
      selected: selected,
      onChoose: (value) {
        Navigator.of(sheet).pop();
        onChoose(value);
      },
    ),
  );

  Future<void> _chooseField({int? index}) {
    final l10n = AppLocalizations.of(context);
    final draft = _draft!;
    final genres = _genres();
    final current = index == null
        ? null
        : smartFieldOf(draft.conditions[index]);
    return _choose<SmartField>(
      title: l10n.smartChooseRule,
      choices: [
        for (final field in smartFieldsOffered(hasGenres: genres.isNotEmpty))
          SmartChoice(field, smartFieldLabel(field, l10n)),
      ],
      selected: current,
      onChoose: (field) {
        final draft = _draft!;
        if (field == current) return;
        final condition = smartDefaultFor(field, genres: genres, now: _now());
        _change(
          index == null
              ? draft.adding(condition)
              : draft.replacing(index, condition),
        );
      },
    );
  }

  Future<void> _chooseOperator(int index) {
    final l10n = AppLocalizations.of(context);
    final condition = _draft!.conditions[index];
    final operators = smartOperatorsOf(smartFieldOf(condition));
    // One operator only: its value is what there is to change.
    if (operators.length == 1) return _chooseValue(index);
    return _choose<SmartOperator>(
      title: smartFieldLabel(smartFieldOf(condition), l10n),
      choices: [
        for (final operator in operators)
          SmartChoice(operator, smartOperatorLabel(operator, l10n)),
      ],
      selected: smartOperatorOf(condition),
      onChoose: (operator) => _change(
        _draft!.replacing(index, smartWithOperator(condition, operator)),
      ),
    );
  }

  Future<void> _chooseValue(int index) {
    final l10n = AppLocalizations.of(context);
    final condition = _draft!.conditions[index];
    void set(SmartCondition next) => _change(_draft!.replacing(index, next));
    switch (condition) {
      case GenreCondition(:final genre, :final exclude):
        final genres = _genres();
        return _choose<String>(
          title: l10n.smartFieldGenre,
          choices: [
            for (final name in [if (!genres.contains(genre)) genre, ...genres])
              SmartChoice(name, name),
          ],
          selected: genre,
          onChoose: (name) => set(GenreCondition(name, exclude: exclude)),
        );
      case YearCondition(:final from, :final to):
        return _sheet(
          (sheet) => SmartNumbersSheet(
            title: l10n.smartChooseYears,
            fields: [
              SmartNumberField(
                label: l10n.smartYearFrom,
                initial: '$from',
                maxLength: 4,
              ),
              SmartNumberField(
                label: l10n.smartYearTo,
                initial: '$to',
                maxLength: 4,
              ),
            ],
            onDone: (texts) {
              final years = smartYearsFrom(texts[0], texts[1]);
              if (years == null) return l10n.smartYearError;
              Navigator.of(sheet).pop();
              set(years);
              return null;
            },
          ),
        );
      case PlayCountCondition(:final comparison, :final count):
        return _sheet(
          (sheet) => SmartNumbersSheet(
            title: l10n.smartFieldPlays,
            fields: [
              SmartNumberField(
                label: smartOperatorLabel(smartOperatorOf(condition), l10n),
                initial: '$count',
                maxLength: '$smartMaxPlays'.length,
              ),
            ],
            onDone: (texts) {
              final plays = smartPlaysFrom(texts.single);
              if (plays == null) return l10n.smartPlaysError;
              Navigator.of(sheet).pop();
              set(PlayCountCondition(comparison, plays));
              return null;
            },
          ),
        );
      case AddedWithinCondition(:final amount, :final unit):
        final current = (amount, unit);
        return _choose<(int, PeriodUnit)>(
          title: l10n.smartChooseAdded,
          choices: [
            for (final choice in [
              if (!smartAddedChoices.contains(current)) current,
              ...smartAddedChoices,
            ])
              SmartChoice(choice, smartPeriodLabel(choice.$1, choice.$2, l10n)),
          ],
          selected: current,
          onChoose: (choice) => set(AddedWithinCondition(choice.$1, choice.$2)),
        );
      case LikedCondition(:final liked):
        return _choose<bool>(
          title: l10n.smartFieldLiked,
          choices: [
            SmartChoice(true, l10n.smartLikedYes),
            SmartChoice(false, l10n.smartLikedNo),
          ],
          selected: liked,
          onChoose: (value) => set(LikedCondition(liked: value)),
        );
    }
  }

  Future<void> _chooseLimit() {
    final l10n = AppLocalizations.of(context);
    final limit = _draft!.limit;
    return _choose<int?>(
      title: l10n.smartChooseLimit,
      choices: [
        for (final choice in [
          ...smartLimitChoices,
          if (!smartLimitChoices.contains(limit)) limit,
        ])
          SmartChoice(choice, smartLimitLabel(choice, l10n)),
      ],
      selected: limit,
      onChoose: (choice) => _change(_draft!.withLimit(choice)),
    );
  }

  Future<void> _chooseSort() {
    final l10n = AppLocalizations.of(context);
    return _choose<SmartSort>(
      title: l10n.smartChooseSort,
      choices: [
        for (final sort in SmartSort.values)
          SmartChoice(sort, smartSortLabel(sort, l10n)),
      ],
      selected: _draft!.sort,
      onChoose: (sort) => _change(_draft!.withSort(sort)),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = PlaylistEditing.nameOf(_name.text);
    final draft = _draft;
    if (name == null || draft == null || _saving) return;
    final editing = ref.read(smartPlaylistEditingProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final playlist = _playlist;
      if (playlist == null) {
        final made = await editing.create(
          name: name,
          match: draft.match,
          conditions: draft.conditions,
          limit: draft.limit,
          sort: draft.sort,
        );
        if (!mounted) return;
        context.pushReplacement(playlistLocation(widget.base, made.id));
      } else {
        await editing.update(
          playlist,
          name: name,
          rule: draft.ruleFor(playlist.id),
        );
        if (!mounted) return;
        context.pop();
      }
    } on Exception {
      if (mounted) setState(() => _error = l10n.smartSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final files = ref.watch(albumArtworkFilesProvider);
    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));
    // Read now, so the sheets have the genres when they open.
    ref.watch(libraryGenresProvider);

    var loading = false;
    if (!_isNew && _draft == null) {
      final id = _id;
      if (id != null) {
        final playlist = ref.watch(appPlaylistProvider(id));
        final rule = ref.watch(smartPlaylistRuleProvider(id));
        if (playlist.isLoading || rule.isLoading) {
          loading = true;
        } else if (playlist.value case final found? when found.isSmart) {
          _fill(found, rule.value);
        }
      }
    }

    final draft = _draft;
    SmartPlaylistViewData? form;
    if (draft != null) {
      final preview = ref.watch(
        smartPlaylistPreviewProvider(draft.ruleFor(_playlist?.id ?? 0)),
      );
      final result = preview.value ?? _lastResult;
      if (preview.value != null) _lastResult = preview.value;
      form = SmartPlaylistViewData(
        draft: draft,
        canSave: _canSave,
        matched: result?.matched,
        tracks: result?.tracks,
        error: _error,
      );
    }

    return StudioSmartPlaylistView(
      name: _name,
      form: form,
      loading: loading,
      artworkOf: artworkOf,
      actions: SmartPlaylistViewActions(
        onClose: () => context.pop(),
        onSave: () => unawaited(_save()),
        onNameChanged: () => setState(() {}),
        onMatch: (match) => _change(_draft!.withMatch(match)),
        onField: (i) => unawaited(_chooseField(index: i)),
        onOperator: (i) => unawaited(_chooseOperator(i)),
        onValue: (i) => unawaited(_chooseValue(i)),
        onRemove: (i) => _change(_draft!.removing(i)),
        onAddRule: () => unawaited(_chooseField()),
        onLimit: () => unawaited(_chooseLimit()),
        onSort: () => unawaited(_chooseSort()),
      ),
    );
  }
}
