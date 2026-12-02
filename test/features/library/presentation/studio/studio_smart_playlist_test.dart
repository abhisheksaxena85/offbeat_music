// WI-047 session 2: Smart playlist (S-52, `B-S52-SmartPlaylist`) in the
// app, on the seeded library (240 fictional songs; genres Ambient, Indie
// and Jazz 60 songs each, Folk 50, one album without a genre; 4 liked
// songs; "Late shift" is a smart playlist without rules): the way in from
// the Library's Playlists list, the artboard's copy, rules added, changed
// and removed through their menus with the live count, All / Any, limit
// and sort, Save (a new playlist opens with its songs), Close, "Edit rules"
// from a smart playlist's options, the Year and Plays sheets' errors, and
// the layout at two phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/smart_playlist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/smart_playlist_sheets.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_smart_playlist_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../library_app.dart';

/// "Late shift", the seed's smart playlist.
const int _lateShift = 4;

Finder _ruleRows() => find.byType(SmartRuleRow);

/// The live count over the songs.
Finder _count(String text) => find.text(text);

/// Opens S-52 from the Studio Library's Playlists list.
Future<LibraryApp> _openNew(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  await tester.tap(find.bySemanticsLabel('New smart playlist'));
  await s.settleData();
  expect(find.byType(SmartPlaylistPage), findsOneWidget);
  return s;
}

/// Picks [label] in the sheet that is open.
Future<void> _pick(LibraryApp s, String label) async {
  await s.tester.tap(find.text(label).last);
  await s.settleData();
}

Future<SmartPlaylistRule?> _rule(LibraryApp s, int id) => s.tester
    .runAsync(() => DriftSmartPlaylistRuleRepository(s.db).forPlaylist(id))
    .then((rule) => rule);

Future<List<Playlist>> _playlists(LibraryApp s) async =>
    (await s.tester.runAsync(() => DriftPlaylistRepository(s.db).all()))!;

void main() {
  testWidgets('the Playlists list\'s "New smart playlist" opens S-52 with '
      'the artboard\'s copy; no rules: every song matches', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);
    expect(find.byType(StudioSmartPlaylistView), findsOneWidget);
    for (final text in [
      'Smart playlist',
      'Save',
      'Name',
      'Include songs that match',
      'All',
      'Any',
      'Add a rule',
      'No limit',
      'Newest first',
      'Updates as you listen',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(_count('240 songs match'), findsOneWidget);
    expect(find.bySemanticsLabel('Close without saving'), findsOneWidget);
    // Save is off until there is a name.
    final save = tester.widget<OffbeatPillButton>(
      find.widgetWithText(OffbeatPillButton, 'Save'),
    );
    expect(save.onPressed, isNull);
    // Rows with lengths, newest first: album 23's last song on top.
    final first = tester.widget<OffbeatTrackRow>(
      find.byType(OffbeatTrackRow).first,
    );
    expect(first.trailing, OffbeatTrackTrailing.duration);
    expect(first.duration, isNotNull);

    // Not on the other lists, nor in Simple (S-52 is Studio only).
    await tester.tap(find.bySemanticsLabel('Close without saving'));
    await s.settleData();
    expect(s.location(), s.library);
    await s.showChip('Albums');
    expect(find.bySemanticsLabel('New smart playlist'), findsNothing);
  });

  testWidgets('rules through their menus: add Genre (the biggest genre), '
      'change the operator and the genre, add Liked, All / Any, remove; '
      'the count follows each change', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);

    await tester.tap(find.text('Add a rule'));
    await s.settleData();
    for (final field in ['Genre', 'Year', 'Plays', 'Added', 'Liked']) {
      expect(find.text(field), findsOneWidget, reason: field);
    }
    await _pick(s, 'Genre');
    expect(_ruleRows(), findsOneWidget);
    // Ambient, Indie and Jazz have 60 songs each: A to Z, Ambient first.
    expect(find.bySemanticsLabel('Remove rule: Genre is Ambient'), findsOne);
    expect(_count('60 songs match'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Genre: is'));
    await s.settleData();
    await _pick(s, 'is not');
    expect(_count('180 songs match'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Genre is not: Ambient'));
    await s.settleData();
    expect(find.text('Folk'), findsOneWidget); // Every genre offered.
    await _pick(s, 'Folk');
    expect(_count('190 songs match'), findsOneWidget);

    await tester.tap(find.text('Add a rule'));
    await s.settleData();
    await _pick(s, 'Liked');
    expect(_ruleRows(), findsNWidgets(2));
    // All: liked and not Folk (the four liked songs; 23/9 is Folk).
    expect(_count('3 songs match'), findsOneWidget);
    await tester.tap(find.text('Any'));
    await s.settleData();
    expect(_count('191 songs match'), findsOneWidget);

    // Liked: Yes → No through its value (its one operator opens it too).
    await tester.tap(find.bySemanticsLabel('Liked: is'));
    await s.settleData();
    await _pick(s, 'No');
    expect(find.bySemanticsLabel('Remove rule: Liked is No'), findsOne);

    await tester.tap(find.bySemanticsLabel('Remove rule: Genre is not Folk'));
    await s.settleData();
    expect(_ruleRows(), findsOneWidget);
    expect(_count('236 songs match'), findsOneWidget);

    // The first part changes the rule's kind (its defaults).
    await tester.tap(find.bySemanticsLabel('Rule: Liked'));
    await s.settleData();
    await _pick(s, 'Plays');
    expect(find.bySemanticsLabel('Remove rule: Plays fewer than 5'), findsOne);
    expect(_count('239 songs match'), findsOneWidget); // 0/0 has 5 plays.
  });

  testWidgets('the Year and Plays sheets take numbers and say what is '
      'wrong', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);
    await tester.tap(find.text('Add a rule'));
    await s.settleData();
    await _pick(s, 'Year');
    final year = find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.label?.startsWith('Year between:') ?? false),
    );
    await tester.tap(year.first);
    await s.settleData();
    expect(find.text('Years'), findsOneWidget);
    final fields = find.descendant(
      of: find.byType(SmartNumbersSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '2015');
    await tester.enterText(fields.at(1), '2012');
    await tester.tap(find.text('Done'));
    await s.settleData();
    expect(
      find.text('Enter years from 1 to 9999, the first not after the second'),
      findsOneWidget,
    );
    await tester.enterText(fields.at(1), '2016');
    await tester.tap(find.text('Done'));
    await s.settleData();
    expect(find.text('Years'), findsNothing);
    expect(
      find.bySemanticsLabel('Remove rule: Year between 2015–2016'),
      findsOne,
    );
    // 2015 is album 5's year, which has none: album 6 (2016) only.
    expect(_count('10 songs match'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Rule: Year'));
    await s.settleData();
    await _pick(s, 'Plays');
    await tester.tap(find.bySemanticsLabel('Plays fewer than: 5'));
    await s.settleData();
    await tester.enterText(find.byType(TextField).last, 'lots');
    await tester.tap(find.text('Done'));
    await s.settleData();
    expect(find.text('Enter a number from 0 to 99999'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '1');
    await tester.tap(find.text('Done'));
    await s.settleData();
    expect(_count('233 songs match'), findsOneWidget);
  });

  testWidgets('limit and sort: Up to 25 songs lists 25, the count stays the '
      'matches; Title orders A to Z', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);
    await tester.tap(find.bySemanticsLabel('Limit'));
    await s.settleData();
    await _pick(s, 'Up to 25 songs');
    expect(find.text('Up to 25 songs'), findsOneWidget);
    expect(_count('240 songs match'), findsOneWidget);
    final view = tester.widget<StudioSmartPlaylistView>(
      find.byType(StudioSmartPlaylistView),
    );
    expect(view.form!.tracks, hasLength(25));

    await tester.tap(find.bySemanticsLabel('Sort by'));
    await s.settleData();
    for (final sort in [
      'Newest first',
      'Oldest first',
      'Title',
      'Artist',
      'Most played',
      'Least played',
      'Random',
    ]) {
      expect(find.text(sort), findsWidgets, reason: sort);
    }
    await _pick(s, 'Title');
    final sorted = tester
        .widget<StudioSmartPlaylistView>(find.byType(StudioSmartPlaylistView))
        .form!
        .tracks!;
    expect(sorted.first.title, 'Aardvark Lullaby'); // The tag edit.
  });

  testWidgets('Save makes the smart playlist and opens it with its songs; '
      'the Library marks it as smart', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);
    final before = (await _playlists(s)).length;
    await tester.enterText(find.byType(TextField), 'Rainy evenings');
    await tester.pump();
    await tester.tap(find.text('Add a rule'));
    await s.settleData();
    await _pick(s, 'Liked');
    await tester.tap(find.text('Save'));
    await s.settleData();

    expect(find.byType(SmartPlaylistPage), findsNothing);
    expect(find.byType(PlaylistPage), findsOneWidget);
    expect(find.text('Rainy evenings'), findsWidgets);
    final playlists = await _playlists(s);
    expect(playlists, hasLength(before + 1));
    final made = playlists.firstWhere((p) => p.name == 'Rainy evenings');
    expect(made.isSmart, isTrue);
    expect(
      await _rule(s, made.id),
      SmartPlaylistRule(
        playlistId: made.id,
        conditions: const [LikedCondition()],
      ),
    );
    // Its four liked songs.
    expect(find.byType(OffbeatTrackRow), findsNWidgets(4));
    // The sort row names the rule's sort, not "Custom order" (owner
    // decision 2026-12-03), and so does the sort sheet.
    expect(find.text('Newest first'), findsOneWidget);
    expect(find.text('Custom order'), findsNothing);
    await tester.tap(find.text('Newest first'));
    await s.settleData();
    expect(find.text('Newest first'), findsNWidgets(2));
    expect(find.text('Custom order'), findsNothing);
    await tester.tap(find.text('Newest first').last);
    await s.settleData();

    // Back: the Library lists it, marked as smart.
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    await s.scrollTo(find.text('Rainy evenings'));
    // It and "Late shift" read "Smart playlist" in place of a count.
    expect(find.text('Smart playlist'), findsNWidgets(2));
  });

  testWidgets('Close leaves without storing anything', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);
    final before = await _playlists(s);
    await tester.enterText(find.byType(TextField), 'Never saved');
    await tester.tap(find.text('Add a rule'));
    await s.settleData();
    await _pick(s, 'Liked');
    await tester.tap(find.bySemanticsLabel('Close without saving'));
    await s.settleData();
    expect(await _playlists(s), hasLength(before.length));
  });

  testWidgets('a smart playlist\'s options offer "Edit rules": the form '
      'opens with its name and rules; Save stores them and goes back to '
      'the playlist, which follows', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    await tester.runAsync(
      () => DriftSmartPlaylistRuleRepository(s.db).save(
        SmartPlaylistRule(
          playlistId: _lateShift,
          conditions: const [LikedCondition()],
          sort: SmartSort.title,
        ),
      ),
    );
    final location = ShellScreens.playlist.locationUnder(s.library, {
      'playlistId': '$_lateShift',
    });
    s.router.go(location);
    await s.settleData();
    expect(find.byType(OffbeatTrackRow), findsNWidgets(4));

    await tester.tap(find.bySemanticsLabel('More options').first);
    await s.settleData();
    await tester.tap(find.text('Edit rules'));
    await s.settleData();
    expect(find.byType(SmartPlaylistPage), findsOneWidget);
    expect(s.location(), '$location/rules');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Late shift',
    );
    expect(find.bySemanticsLabel('Remove rule: Liked is Yes'), findsOne);
    expect(find.text('Title'), findsOneWidget);
    expect(_count('4 songs match'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Limit'));
    await s.settleData();
    await _pick(s, 'Up to 25 songs');
    await tester.tap(find.bySemanticsLabel('Remove rule: Liked is Yes'));
    await s.settleData();
    await tester.enterText(find.byType(TextField), 'Everything');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await s.settleData();

    expect(find.byType(SmartPlaylistPage), findsNothing);
    expect(s.location(), location);
    expect(
      await _rule(s, _lateShift),
      SmartPlaylistRule(
        playlistId: _lateShift,
        conditions: const [],
        limit: 25,
        sort: SmartSort.title,
      ),
    );
    final stored = await s.tester.runAsync(
      () => DriftPlaylistRepository(s.db).byId(_lateShift),
    );
    expect(stored!.name, 'Everything');
    expect(stored.isSmart, isTrue);
    await s.settleData();
    expect(find.text('Everything'), findsWidgets);
  });

  testWidgets('an app playlist that is not smart has no "Edit rules"', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(
      ShellScreens.playlist.locationUnder(s.library, {'playlistId': '1'}),
    );
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('More options').first);
    await s.settleData();
    expect(find.text('Edit rules'), findsNothing);
    expect(find.text('Delete playlist'), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('S-52 at ${size.width.toInt()} × ${size.height.toInt()}, '
          'text × $scale: no overflow, every target at least 48', (
        tester,
      ) async {
        setScreen(tester, size, scale);
        final s = await _openNew(tester);
        for (final field in ['Genre', 'Added', 'Plays']) {
          await tester.ensureVisible(find.text('Add a rule'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add a rule'));
          await s.settleData();
          await _pick(s, field);
        }
        expect(_ruleRows(), findsNWidgets(3));
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        final scroll = find.descendant(
          of: find.byType(StudioSmartPlaylistView),
          matching: find.byType(Scrollable),
        );
        await tester.drag(scroll.first, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
