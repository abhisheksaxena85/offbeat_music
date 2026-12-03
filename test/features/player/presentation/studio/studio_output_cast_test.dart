// WI-063: S-37 Output's Cast devices (`B-S37-OutputDevice`, ADR-013), in
// the app on fakes (a fake Cast service, file server and receiver), opened
// from Now Playing's output chip. Every state: searching, none found (a
// Wi-Fi hint), devices with their kind, the Nearby devices reason while
// Android asks, refused (how to allow it), no Wi-Fi, connecting, connected
// (checked, the slider sets the device's volume, the phone's rows bring the
// music back), the device refusing, the connection lost. TalkBack labels
// for the rows and the line. Now Playing's chip, the Studio tab and Car
// mode name the device while casting.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/cast_providers.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';
import 'package:offbeat_music/features/player/domain/cast_media_server.dart';
import 'package:offbeat_music/features/player/presentation/shared/cast_picker_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_sheet.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_car_mode_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_hub_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_output_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../support/fake_cast_media_server.dart';
import '../../support/fake_cast_service.dart';
import '../../support/fake_remote_player.dart';
import '../now_playing_app.dart';
import '../now_playing_support.dart';

const _tv = CastDevice(id: 'tv', name: 'Kitchen display', model: 'Chromecast');
const _speaker = CastDevice(id: 'sp', name: 'Living room', model: 'Nest Audio');

/// A file server whose start waits for [answer] (while Android's Nearby
/// devices question is on screen).
final class _AskingServer implements CastMediaServer {
  final inner = FakeCastMediaServer();
  Completer<void>? gate;

  /// Answers the question: granted, or refused.
  void answer({required bool granted}) {
    final g = gate!;
    gate = null;
    if (granted) {
      g.complete();
    } else {
      g.completeError(const CastServerUnavailable('localNetworkDenied'));
    }
  }

  @override
  Future<void> start() async {
    final g = gate;
    if (g != null) await g.future;
    await inner.start();
  }

  @override
  Future<Map<String, CastServedMedia>> serve(List<CastMediaEntry> entries) =>
      inner.serve(entries);

  @override
  Future<void> stop() => inner.stop();
}

final class _Cast {
  _Cast(this.app, this.service, this.server);

  final NowPlayingApp app;
  final FakeCastService service;
  final _AskingServer server;

  WidgetTester get tester => app.tester;

  Future<void> settle() => app.settleAll();

  /// Lets the sheet's search window pass (casting goes on).
  Future<void> pass() async {
    await tester.pump(castSearchWindow);
    await settle();
  }

  /// Stops casting and playback and lets the sheet's search window pass,
  /// so no timer is left behind.
  Future<void> finish() async {
    await service.disconnect();
    await settle();
    await app.app.handler.pause();
    await tester.pump(castSearchWindow);
    await settle();
  }
}

/// Studio's Now Playing on fakes with the Output sheet open; [found] are
/// the Cast devices on the "Wi-Fi".
Future<_Cast> _open(
  WidgetTester tester, {
  List<CastDevice> found = const [_tv, _speaker],
}) async {
  useScreen(tester, artboardPhone);
  final service = FakeCastService()..found = found;
  final server = _AskingServer();
  final app = await NowPlayingApp.launch(
    tester,
    AppMode.studio,
    overrides: [
      castServiceProvider.overrideWithValue(service),
      castMediaServerProvider.overrideWithValue(server),
      castRemotePlayerProvider.overrideWithValue(FakeRemotePlayer.new),
    ],
  );
  // Not awaited: the app's providers may hold paused subscriptions, whose
  // done events never come in the test's zone.
  addTearDown(() => unawaited(service.dispose()));
  await app.open();
  await _openSheet(tester, app);
  return _Cast(app, service, server);
}

Future<void> _openSheet(WidgetTester tester, NowPlayingApp app) async {
  await tester.tap(find.byKey(const ValueKey('StudioNowPlayingChips.output')));
  await app.settleAll();
  expect(find.byType(OutputSheet), findsOneWidget);
}

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(OutputSheet), matching: find.text(text));

Finder _castRow(String name) =>
    find.ancestor(of: _inSheet(name), matching: find.byType(CastDeviceRow));

CastRow _castRowOf(WidgetTester tester, String name) =>
    tester.widget<CastDeviceRow>(_castRow(name)).row;

Finder _phoneRow(String name) =>
    find.ancestor(of: _inSheet(name), matching: find.byType(OutputDeviceRow));

Finder get _line => find.byType(CastNoticeLine);

String _lineText(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: _line, matching: find.byType(Text)).first)
    .data!;

Finder get _chip => find.byKey(const ValueKey('StudioNowPlayingChips.output'));

void main() {
  testWidgets('devices are listed under the phone\'s outputs with their kind '
      '(`B-S37`: "Wi-Fi speaker", "Cast"); each is a button that casts', (
    tester,
  ) async {
    final c = await _open(tester);
    expect(c.service.searches, 1, reason: 'searching while the sheet is open');
    expect(_inSheet('Kitchen display'), findsOneWidget);
    expect(_inSheet('Cast'), findsOneWidget);
    expect(_inSheet('Living room'), findsOneWidget);
    expect(_inSheet('Wi-Fi speaker'), findsOneWidget);
    expect(_line, findsNothing, reason: 'nothing to say once found');

    // Below the phone's rows, above "Choose another device", in name order
    // as the service gives them.
    final phoneY = tester.getCenter(_phoneRow('This phone')).dy;
    final tvY = tester.getCenter(_castRow('Kitchen display')).dy;
    final speakerY = tester.getCenter(_castRow('Living room')).dy;
    final chooseY = tester.getCenter(find.byType(OutputChooseAnotherRow)).dy;
    expect(phoneY < tvY && tvY < speakerY && speakerY < chooseY, isTrue);

    expect(
      tester.getSemantics(_castRow('Kitchen display')),
      matchesSemantics(
        label: 'Kitchen display\nCast',
        hint: 'Cast to this device',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isFocusable: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    expect(tester.getSize(_castRow('Kitchen display')).height >= 60, isTrue);
    await c.finish();
    expect(c.service.searches, 1);
  });

  testWidgets('searching: "Looking for Cast devices…"; none found after the '
      'search window: a hint about the Wi-Fi; a device appearing later '
      'replaces the line', (tester) async {
    final c = await _open(tester, found: const []);
    expect(_lineText(tester), 'Looking for Cast devices on your Wi-Fi…');
    expect(
      tester.getSemantics(
        find.descendant(of: _line, matching: find.byType(Text)).first,
      ),
      matchesSemantics(
        isLiveRegion: true,
        label: 'Looking for Cast devices on your Wi-Fi…',
      ),
    );

    await c.finish();
    expect(
      _lineText(tester),
      'No Cast devices found. Check that the phone and the device are on '
      'the same Wi-Fi.',
    );

    c.service.found = const [_tv];
    await c.settle();
    expect(_line, findsNothing);
    expect(_inSheet('Kitchen display'), findsOneWidget);
  });

  testWidgets('connect: "Connecting…", then "Connected" with the check; the '
      'phone\'s row is no longer current; the chip names the device', (
    tester,
  ) async {
    final c = await _open(tester);
    c.service.holdConnecting = true;
    await tester.tap(_castRow('Kitchen display'));
    await c.settle();
    expect(c.service.connects, [_tv]);
    expect(c.server.inner.running, isTrue, reason: 'checked before connect');
    expect(
      _castRowOf(tester, 'Kitchen display').state,
      CastRowState.connecting,
    );
    expect(_inSheet('Connecting…'), findsOneWidget);
    expect(
      tester.widget<OutputDeviceRow>(_phoneRow('This phone')).row.current,
      isTrue,
      reason: 'the phone plays until the device answers',
    );

    c.service.receiverConnected();
    await c.settle();
    expect(_castRowOf(tester, 'Kitchen display').current, isTrue);
    expect(_inSheet('Connected'), findsOneWidget);
    expect(
      tester.widget<OutputDeviceRow>(_phoneRow('This phone')).row.current,
      isFalse,
    );
    expect(
      tester.getSemantics(_castRow('Kitchen display')),
      matchesSemantics(
        label: 'Kitchen display\nConnected',
        hint: 'Stop casting',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isSelected: true,
        isFocusable: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    expect(
      tester.getSemantics(_phoneRow('This phone')),
      matchesSemantics(
        label: 'This phone\nSpeaker',
        hint: 'Play on this phone',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isFocusable: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    expect(
      find.descendant(of: _chip, matching: find.text('Kitchen display')),
      findsOneWidget,
    );
    await c.finish();
  });

  testWidgets('while casting the slider sets the device\'s own volume, '
      'named for it', (tester) async {
    final c = await _open(tester);
    c.service.receiverVolume = 0.5;
    await tester.tap(_castRow('Kitchen display'));
    await c.settle();
    final slider = find.byType(OutputVolumeSlider);
    expect(
      tester.getSemantics(slider),
      matchesSemantics(
        label: 'Volume on Kitchen display',
        value: '50%',
        increasedValue: '55%',
        decreasedValue: '45%',
        isSlider: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    final phoneAsked = List.of(c.app.volume.asked);
    tester.semantics.performAction(
      find.semantics.byLabel('Volume on Kitchen display'),
      SemanticsAction.increase,
    );
    await c.settle();
    expect(c.service.volumes, [0.55]);
    expect(c.app.volume.asked, phoneAsked, reason: 'not the phone\'s volume');

    await tester.tapAt(tester.getTopRight(slider) + const Offset(-1, 24));
    await c.settle();
    expect(c.service.volumes.last, 1.0);
    await c.finish();
  });

  testWidgets('tapping the device in use, or the phone, stops casting: the '
      'phone has the music again', (tester) async {
    final c = await _open(tester);
    await tester.tap(_castRow('Kitchen display'));
    await c.settle();
    await tester.tap(_castRow('Kitchen display'));
    await c.settle();
    expect(c.service.disconnects, 1);
    expect(c.service.session, CastSessionState.off);
    expect(
      tester.widget<OutputDeviceRow>(_phoneRow('This phone')).row.current,
      isTrue,
    );
    expect(_line, findsNothing, reason: 'stopping is not a lost connection');

    await tester.tap(_castRow('Living room'));
    await c.settle();
    expect(_castRowOf(tester, 'Living room').current, isTrue);
    await tester.tap(_phoneRow('This phone'));
    await c.settle();
    expect(c.service.disconnects, 2);
    expect(c.app.app.handler.isCasting, isFalse);
    await c.finish();
  });

  testWidgets('first tap: while Android asks for Nearby devices the line '
      'says why; allowed, it connects', (tester) async {
    final c = await _open(tester);
    c.server.gate = Completer<void>();
    await tester.tap(_castRow('Kitchen display'));
    await tester.pump();
    expect(_line, findsNothing, reason: 'no flash when it answers at once');
    await tester.pump(castAskingDelay);
    await tester.pump();
    expect(
      _lineText(tester),
      'Offbeat needs Nearby devices to reach Kitchen display on your Wi-Fi.',
    );
    expect(
      _castRowOf(tester, 'Kitchen display').state,
      CastRowState.connecting,
    );
    expect(c.service.connects, isEmpty, reason: 'asked before connecting');

    c.server.answer(granted: true);
    await c.settle();
    expect(_line, findsNothing);
    expect(_castRowOf(tester, 'Kitchen display').current, isTrue);
    await c.finish();
  });

  testWidgets('refused: the phone plays on, nothing is sent to the device, '
      'and the line says how to allow it with "Open settings"', (tester) async {
    final c = await _open(tester);
    await c.app.app.handler.play();
    await c.settle();
    c.server.gate = Completer<void>();
    await tester.tap(_castRow('Kitchen display'));
    await tester.pump(castAskingDelay);
    c.server.answer(granted: false);
    await c.settle();
    expect(c.service.connects, isEmpty);
    expect(c.app.app.handler.playbackState.value.playing, isTrue);
    expect(_castRowOf(tester, 'Kitchen display').state, CastRowState.idle);
    expect(
      _lineText(tester),
      'Casting needs the Nearby devices permission. Allow it in Settings › '
      'Permissions.',
    );
    final open = find.descendant(
      of: _line,
      matching: find.text('Open settings'),
    );
    expect(open, findsOneWidget);
    expect(tester.getSize(open).height, greaterThanOrEqualTo(16));
    await tester.tap(open);
    await c.settle();
    expect(c.app.app.source.openSettingsCount, 1);
    await c.finish();
  });

  testWidgets('no Wi-Fi: said, nothing connects', (tester) async {
    final c = await _open(tester);
    c.server.inner.startError = const CastServerUnavailable('noWifi');
    await tester.tap(_castRow('Living room'));
    await c.settle();
    expect(_lineText(tester), 'Connect the phone to Wi-Fi to cast.');
    expect(c.service.connects, isEmpty);
    await c.finish();
  });

  testWidgets('the device refuses: "Couldn\'t connect to …"; a new tap '
      'clears it', (tester) async {
    final c = await _open(tester);
    c.service.connectResult = false;
    await tester.tap(_castRow('Living room'));
    await c.settle();
    expect(_lineText(tester), "Couldn't connect to Living room.");
    expect(_castRowOf(tester, 'Living room').state, CastRowState.idle);

    c.service.connectResult = true;
    await tester.tap(_castRow('Living room'));
    await c.settle();
    expect(_line, findsNothing);
    expect(_castRowOf(tester, 'Living room').current, isTrue);
    await c.finish();
  });

  testWidgets('lost connection: back on the phone, paused, and said — also '
      'when the sheet was closed; told once', (tester) async {
    final c = await _open(tester);
    await tester.tap(_castRow('Kitchen display'));
    await c.settle();
    await c.app.app.handler.play();
    await c.settle();

    // Closed, then the device drops off.
    await tester.tap(find.bySemanticsLabel('Close'));
    await c.pass();
    expect(find.byType(OutputSheet), findsNothing);
    c.service.receiverEnded();
    await c.settle();
    expect(c.app.app.handler.isCasting, isFalse);
    expect(c.app.app.handler.playbackState.value.playing, isFalse);
    expect(
      find.descendant(of: _chip, matching: find.text('Kitchen display')),
      findsNothing,
    );

    await _openSheet(tester, c.app);
    expect(
      _lineText(tester),
      'Lost connection to Kitchen display. The music is back on this phone, '
      'paused.',
    );
    expect(
      tester.widget<OutputDeviceRow>(_phoneRow('This phone')).row.current,
      isTrue,
    );

    await tester.tap(find.bySemanticsLabel('Close'));
    await c.pass();
    await _openSheet(tester, c.app);
    expect(_line, findsNothing, reason: 'told once');
    await c.finish();
  });

  testWidgets('Car mode and the Studio tab name the device while casting', (
    tester,
  ) async {
    final c = await _open(tester);
    await tester.tap(_castRow('Living room'));
    await c.settle();
    await tester.tap(find.bySemanticsLabel('Close'));
    await c.pass();

    // The Studio tab's Output tile.
    c.app.router.go('/x/studio');
    await c.settle();
    expect(
      find.descendant(
        of: find.byType(StudioHubView),
        matching: find.text('Living room'),
      ),
      findsOneWidget,
    );

    // Car mode, from the Studio tab.
    unawaited(c.app.router.push('/x/studio/car-mode'));
    await c.settle();
    expect(
      find.descendant(
        of: find.byType(CarModeHeader),
        matching: find.text('Car mode · On Living room'),
      ),
      findsOneWidget,
    );
    c.service.receiverEnded();
    await c.settle();
    expect(
      find.descendant(
        of: find.byType(CarModeHeader),
        matching: find.text('Car mode'),
      ),
      findsOneWidget,
    );
    expect(find.byType(StudioNowPlayingChips), findsNothing);
    await c.finish();
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale, with Cast devices and a '
          'long line', (tester) async {
        useScreen(tester, size);
        final outputs = FakeOutputs()
          ..now = const [
            AudioOutput.speaker,
            AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
          ];
        final service = FakeCastService()
          ..found = const [
            _tv,
            _speaker,
            CastDevice(
              id: 'long',
              name: 'The rather long name of the upstairs landing speaker',
              model: 'Nest Audio',
            ),
          ];
        addTearDown(() => unawaited(service.dispose()));
        await tester.pumpWidget(
          nowPlayingHost(
            const Align(
              alignment: Alignment.bottomCenter,
              child: OutputSheet(),
            ),
            size: size,
            textScale: scale,
            overrides: [
              audioOutputsSourceProvider.overrideWithValue(outputs.stream),
              outputVolumeControlProvider.overrideWithValue(FakeOutputVolume()),
              castServiceProvider.overrideWithValue(service),
              castDevicesProvider.overrideWith(
                (ref) => ref.watch(castServiceProvider).devices(),
              ),
              castProblemsProvider.overrideWith(
                () => _FixedProblem(const CastAccessRefused(_tv)),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(CastDeviceRow), findsNWidgets(3));
        expect(_line, findsOneWidget);
        for (final row in tester.widgetList(find.byType(CastDeviceRow))) {
          expect(
            tester.getSize(find.byWidget(row)).height,
            greaterThanOrEqualTo(60),
          );
        }
        final open = find.ancestor(
          of: find.text('Open settings'),
          matching: find.byType(OffbeatLinkButton),
        );
        expect(tester.getSize(open).height, greaterThanOrEqualTo(48));
        await tester.pump(castSearchWindow);
      });
    }
  }
}

/// A problem that is already there when the sheet opens.
final class _FixedProblem extends CastProblems {
  _FixedProblem(this.problem);

  final CastProblem problem;

  @override
  CastProblem? build() => problem;
}
