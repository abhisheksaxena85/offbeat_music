// Now Playing's shared parts (WI-036 session 1) in both modes' skeletons:
// geometry against A-S30 / B-S30 (transport at y = 600 on the 390 × 844
// phone), every control on the real handler over the fake engine, the seek,
// the accent and glow cross-fade on a track change (fake palette per album),
// the links, and layout at two sizes × two text scales.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/components/music/glow.dart';
import 'package:offbeat_music/design/components/music/seek_bar.dart';
import 'package:offbeat_music/design/components/music/sleeve_hero.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../library/data/seeded_library.dart';
import '../now_playing_support.dart';

/// The mode's layout on the current track, as the page shows it (without
/// the router; [links] records what the links ask for).
class _Screen extends ConsumerWidget {
  const _Screen(this.mode, this.links);

  final AppMode mode;
  final List<String> links;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(nowPlayingTrackProvider);
    final navigation = NowPlayingNavigation(
      close: () => links.add('close'),
      openSource: () => links.add('album'),
      openArtist: () => links.add('artist'),
      moreOptions: () => links.add('options'),
    );
    return NowPlayingFrame(
      child: track == null
          ? const SizedBox.shrink()
          : mode == AppMode.simple
          ? SimpleNowPlayingView(track: track, navigation: navigation)
          : StudioNowPlayingView(track: track, navigation: navigation),
    );
  }
}

void main() {
  late NowPlayingFakes fakes;
  late List<String> links;

  Future<void> open(
    WidgetTester tester,
    AppMode mode, {
    bool dark = true,
    Size size = artboardPhone,
    double textScale = 1,
    bool reduceMotion = false,
    List<(int, int)> queue = const [(0, 0), (1, 0), (2, 0)],
  }) async {
    final db = (await tester.runAsync(
      () => openSeededLibrary(closeStreamsSynchronously: true),
    ))!;
    fakes = NowPlayingFakes.on(db);
    addTearDown(() async {
      await fakes.closeHandler();
      await tester.runAsync(db.close);
    });
    links = [];
    useScreen(tester, size);
    await fakes.queue(queue);
    await tester.pumpWidget(
      nowPlayingHost(
        _Screen(mode, links),
        overrides: fakes.overrides,
        dark: dark,
        size: size,
        textScale: textScale,
        disableAnimations: reduceMotion,
      ),
    );
    await settle(tester);
  }

  for (final mode in AppMode.values) {
    final simple = mode == AppMode.simple;
    final metrics = simple
        ? NowPlayingMetrics.simple
        : NowPlayingMetrics.studio;

    group(mode.name, () {
      testWidgets('places sleeve, title and transport as the artboard: '
          'transport at y = 600', (tester) async {
        await open(tester, mode);
        final track = seedTrack(0, 0);

        final sleeve = tester.getRect(find.byType(OffbeatSleeveHero));
        expect(sleeve.left, 20);
        expect(sleeve.top, simple ? 54 + 48 + 8 : 54 + 48);
        expect(sleeve.size, Size.square(simple ? 310 : 280));

        final title = tester.getRect(find.byType(NowPlayingTitleBlock));
        expect(title.top, sleeve.bottom + (simple ? 24 : 16));
        expect(title.height, 62);
        expect(find.text(track.title), findsOneWidget);
        expect(find.text(track.artist), findsWidgets);
        expect(find.text(track.album), findsOneWidget);
        expect(find.text('Playing from'), findsOneWidget);

        final transport = tester.getRect(find.byType(NowPlayingTransport));
        expect(transport.top, 600);
        expect(transport.height, 76);
        expect(
          NowPlayingMetrics.transportTop(metrics),
          600 - artboardStatusBar,
        );
        final play = find.byType(OffbeatPlayPauseButton);
        expect(tester.getCenter(play).dx, 195);
        expect(tester.getCenter(play).dy, 638);

        // The seek bar's band: Simple's at 532–552 (26 under the title).
        if (simple) {
          final seek = tester.getRect(find.byType(OffbeatSeekBar));
          expect(seek.top + OffbeatSeekBar.hitOverhang, title.bottom + 26);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('the next track peeks beside the sleeve; tapping it plays '
          'it', (tester) async {
        await open(tester, mode);
        final peek = find.byKey(const ValueKey('NowPlayingSleeveRow.next'));
        expect(peek, findsOneWidget);
        expect(tester.getTopLeft(peek).dx, 20 + metrics.sleeveSize + 16);
        // Only its first ~40 px are on screen.
        final rect = tester.getRect(peek);
        await tester.tapAt(Offset(rect.left + 12, rect.center.dy));
        await settle(tester);
        expect(find.text(seedTrack(1, 0).title), findsOneWidget);
      });

      testWidgets('transport: play / pause morphs, previous, next, shuffle, '
          'repeat', (tester) async {
        await open(tester, mode);
        Finder button(String label) => find.bySemanticsLabel(label);

        expect(button('Play'), findsOneWidget);
        await tester.tap(find.byType(OffbeatPlayPauseButton));
        await settle(tester);
        expect(fakes.handler.playbackState.value.playing, isTrue);
        expect(button('Pause'), findsOneWidget);
        expect(
          _radiusOf(tester),
          NowPlayingMetrics.playSize / 2,
          reason: 'round while playing',
        );
        await tester.tap(find.byType(OffbeatPlayPauseButton));
        await settle(tester);
        expect(fakes.handler.playbackState.value.playing, isFalse);
        expect(_radiusOf(tester), NowPlayingMetrics.playPausedRadius);

        await tester.tap(button('Next track').last);
        await settle(tester);
        expect(find.text(seedTrack(1, 0).title), findsOneWidget);
        await tester.tap(button('Previous track'));
        await settle(tester);
        expect(find.text(seedTrack(0, 0).title), findsOneWidget);

        await tester.tap(button('Shuffle'));
        await settle(tester);
        expect(
          fakes.handler.playbackState.value.shuffleMode.name,
          isNot('none'),
        );

        expect(find.byKey(NowPlayingTransport.repeatOneKey), findsNothing);
        await tester.tap(button('Repeat'));
        await settle(tester);
        expect(button('Repeat all'), findsOneWidget);
        await tester.tap(button('Repeat all'));
        await settle(tester);
        expect(button('Repeat one'), findsOneWidget);
        expect(find.byKey(NowPlayingTransport.repeatOneKey), findsOneWidget);
        await tester.tap(button('Repeat one'));
        await settle(tester);
        expect(button('Repeat'), findsOneWidget);
      });

      testWidgets('shuffle and repeat "on" are not in the accent (§2.2)', (
        tester,
      ) async {
        await open(tester, mode);
        await tester.tap(find.bySemanticsLabel('Shuffle'));
        await tester.tap(find.bySemanticsLabel('Repeat'));
        await settle(tester);
        final accent = _accentAt(tester);
        final t = tokensAt(tester, find.byType(NowPlayingTransport));
        for (final label in ['Shuffle', 'Repeat all']) {
          final icon = find.descendant(
            of: find.bySemanticsLabel(label),
            matching: find.byType(Icon),
          );
          final color = tester.widget<Icon>(icon).color;
          expect(color, t.text1, reason: label);
          expect(color, isNot(accent), reason: label);
        }
      });

      testWidgets('like: fills the heart in the accent and stores it; again '
          'takes it back', (tester) async {
        await open(tester, mode);
        final id = seedTrackId(0, 0);
        final stored = await tester.runAsync(() => _likes(fakes, id));
        final likedBefore = stored!;

        await tester.tap(find.bySemanticsLabel('Like'));
        await settle(tester);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Like')),
          likedBefore
              ? isNot(matchesSemantics(isSelected: true))
              : matchesSemantics(
                  isSelected: true,
                  hasSelectedState: true,
                  isButton: true,
                  hasTapAction: true,
                  hasFocusAction: true,
                  isFocusable: true,
                  hasEnabledState: true,
                  isEnabled: true,
                  label: 'Like',
                ),
        );
        if (!likedBefore) {
          final icon = find.descendant(
            of: find.byType(NowPlayingTitleBlock),
            matching: find.byType(CustomPaint),
          );
          expect(icon, findsWidgets, reason: 'the filled heart is painted');
        }
        final after = await tester.runAsync(() => _likes(fakes, id));
        expect(after, !likedBefore);

        await tester.tap(find.bySemanticsLabel('Like'));
        await settle(tester);
        final again = await tester.runAsync(() => _likes(fakes, id));
        expect(again, likedBefore);
      });

      testWidgets('a tap on the seek bar seeks the player and shows there', (
        tester,
      ) async {
        await open(tester, mode);
        final bar = tester.getRect(find.byType(OffbeatSeekBar));
        final length = seedTrack(0, 0).duration;
        await tester.tapAt(
          Offset(
            bar.left + bar.width / 2,
            bar.top + OffbeatSeekBar.hitOverhang + 10,
          ),
        );
        await settle(tester);
        final position = fakes.engine.position;
        expect((position - length * 0.5).inMilliseconds.abs(), lessThan(1000));
        final seekBar = tester.widget<OffbeatSeekBar>(
          find.byType(OffbeatSeekBar),
        );
        expect(seekBar.position, position);
        expect(seekBar.duration, length);
      });

      testWidgets('links: close, album, artist, more options', (tester) async {
        await open(tester, mode);
        await tester.tap(find.bySemanticsLabel('Close player'));
        await tester.tap(find.text(seedTrack(0, 0).album));
        await tester.tap(
          find
              .descendant(
                of: find.byType(NowPlayingTitleBlock),
                matching: find.text(seedTrack(0, 0).artist),
              )
              .last,
        );
        await tester.tap(find.bySemanticsLabel('More options'));
        await tester.pump();
        expect(links, ['close', 'album', 'artist', 'options']);
      });

      testWidgets('accent and glow cross-fade over 600 ms on a track '
          'change', (tester) async {
        await open(tester, mode);
        final from = fakePaletteOf(seedAlbums[0]);
        final to = fakePaletteOf(seedAlbums[1]);
        expect(_accentAt(tester), from.accentDark);
        expect(_glowAt(tester), from.glow);

        await fakes.handler.skipToNext();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final mid = _accentAt(tester);
        expect(mid, isNot(from.accentDark));
        expect(mid, isNot(to.accentDark));
        expect(
          fillOf(tester, find.byType(OffbeatPlayPauseButton)),
          mid,
          reason: 'the play button carries the accent',
        );
        await tester.pump(const Duration(milliseconds: 320));
        expect(_accentAt(tester), to.accentDark);
        expect(_glowAt(tester), to.glow);
      });

      testWidgets('reduce motion: the accent changes over 120 ms', (
        tester,
      ) async {
        await open(tester, mode, reduceMotion: true);
        await fakes.handler.skipToNext();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));
        expect(_accentAt(tester), fakePaletteOf(seedAlbums[1]).accentDark);
      });

      testWidgets('light theme: Ink play button with a Bone glyph; the '
          'liked heart in the light accent', (tester) async {
        await open(tester, mode, dark: false);
        final t = tokensAt(tester, find.byType(NowPlayingTransport));
        expect(fillOf(tester, find.byType(OffbeatPlayPauseButton)), t.text1);
        final glyph = find.descendant(
          of: find.byType(OffbeatPlayPauseButton),
          matching: find.byType(CustomPaint),
        );
        expect(glyph, findsWidgets);
        expect(
          _accentAt(tester),
          fakePaletteOf(seedAlbums[0]).accentLight,
          reason: 'the light theme uses the tone-40 accent',
        );
      });

      for (final size in screenSizes) {
        for (final scale in textScales) {
          testWidgets('lays out at ${size.width.round()} × '
              '${size.height.round()}, text × $scale', (tester) async {
            await open(tester, mode, size: size, textScale: scale);
            expect(tester.takeException(), isNull);
            expect(find.byType(NowPlayingTransport), findsOneWidget);
            final sleeve = tester.getSize(find.byType(OffbeatSleeveHero));
            expect(sleeve.width, lessThanOrEqualTo(size.width - 40));
          });
        }
      }
    });
  }

  testWidgets('nothing that can be liked: the heart is disabled', (
    tester,
  ) async {
    await open(tester, AppMode.simple);
    const block = NowPlayingTitleBlock(
      track: NowPlayingTrack(
        id: 'tone-1',
        title: 'Tone',
        artist: '',
        album: '',
        duration: Duration.zero,
      ),
      liked: false,
      onLike: null,
    );
    await tester.pumpWidget(
      nowPlayingHost(const Scaffold(body: block), overrides: fakes.overrides),
    );
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Like')),
      matchesSemantics(
        label: 'Like',
        isButton: true,
        hasEnabledState: true,
        hasSelectedState: true,
      ),
    );
  });

  test('both modes put the transport 546 below the status bar', () {
    expect(NowPlayingMetrics.transportTop(NowPlayingMetrics.simple), 546);
    expect(NowPlayingMetrics.transportTop(NowPlayingMetrics.studio), 546);
  });

  test('the fallback palette is Brass', () {
    expect(fakePaletteOf(null), AccentPalette.fallback);
  });
}

/// Whether [id] is stored as liked.
Future<bool> _likes(NowPlayingFakes fakes, MediaId id) async =>
    await DriftLikeRepository(fakes.db).forTrack(id) != null;

/// Lets the handler, the database and the frames settle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

double _radiusOf(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find
        .descendant(
          of: find.byType(OffbeatPlayPauseButton),
          matching: find.byType(AnimatedContainer),
        )
        .first,
  );
  final shape =
      (container.decoration! as ShapeDecoration).shape
          as RoundedRectangleBorder;
  return (shape.borderRadius as BorderRadius).topLeft.x;
}

Color _accentAt(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(NowPlayingTransport)))
        .colorScheme
        .primary;

Color _glowAt(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(OffbeatGlow)))
        .extension<OffbeatColors>()!
        .glow;
