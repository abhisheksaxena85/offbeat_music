// WI-063: the Cast section's pure parts: rows from the found devices and
// the session, the one line, speaker or screen, the words.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';
import 'package:offbeat_music/features/player/presentation/shared/cast_picker_controller.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

const _tv = CastDevice(id: 'tv', name: 'Kitchen display', model: 'Chromecast');
const _speaker = CastDevice(id: 'sp', name: 'Living room', model: 'Nest Audio');

void main() {
  late AppLocalizations l10n;
  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('castRowsOf', () {
    test('idle rows for the found devices, in their order', () {
      expect(castRowsOf(const [_tv, _speaker], CastSessionState.off, null), [
        const CastRow(_tv, CastRowState.idle),
        const CastRow(_speaker, CastRowState.idle),
      ]);
    });

    test('the session\'s device follows the session; a pending one is '
        'connecting', () {
      for (final (connection, state) in const [
        (CastConnection.connecting, CastRowState.connecting),
        (CastConnection.connected, CastRowState.connected),
        (CastConnection.disconnecting, CastRowState.disconnecting),
      ]) {
        final rows = castRowsOf(
          const [_tv, _speaker],
          CastSessionState(connection, device: _tv),
          null,
        );
        expect(rows.first.state, state, reason: '$connection');
        expect(rows.last.state, CastRowState.idle);
      }
      expect(
        castRowsOf(const [_tv], CastSessionState.off, _tv).single.state,
        CastRowState.connecting,
      );
    });

    test('the session\'s device stays listed when the search drops it', () {
      final rows = castRowsOf(
        const [_speaker],
        const CastSessionState(CastConnection.connected, device: _tv),
        null,
      );
      expect(rows.map((r) => r.device), [_speaker, _tv]);
      expect(rows.last.current, isTrue);
    });
  });

  group('castNoticeOf', () {
    test('the Nearby devices reason first, then a problem, then the '
        'search while nothing is found', () {
      expect(
        castNoticeOf(
          anyFound: true,
          searchTimedOut: true,
          asking: _tv,
          problem: const CastNoWifi(),
        ),
        const CastAsking(_tv),
      );
      expect(
        castNoticeOf(
          anyFound: true,
          searchTimedOut: false,
          asking: null,
          problem: const CastNoWifi(),
        ),
        const CastProblemNotice(CastNoWifi()),
      );
      expect(
        castNoticeOf(
          anyFound: true,
          searchTimedOut: false,
          asking: null,
          problem: null,
        ),
        isNull,
      );
      expect(
        castNoticeOf(
          anyFound: false,
          searchTimedOut: false,
          asking: null,
          problem: null,
        ),
        const CastSearching(),
      );
      expect(
        castNoticeOf(
          anyFound: false,
          searchTimedOut: true,
          asking: null,
          problem: null,
        ),
        const CastNoneFound(),
      );
    });

    test('every notice has its words', () {
      expect(castNoticeText(l10n, const CastAsking(_tv)), contains('Nearby'));
      expect(
        castNoticeText(l10n, const CastProblemNotice(CastAccessRefused(_tv))),
        contains('Settings'),
      );
      expect(
        castNoticeText(l10n, const CastProblemNotice(CastConnectFailed(_tv))),
        "Couldn't connect to Kitchen display.",
      );
      expect(
        castNoticeText(
          l10n,
          const CastProblemNotice(CastConnectionLost(_speaker)),
        ),
        startsWith('Lost connection to Living room.'),
      );
    });
  });

  test('speakers by model; screens otherwise (and when the model does not '
      'say)', () {
    for (final model in [
      'Nest Audio',
      'Google Home',
      'Google Home Mini',
      'Nest Mini',
      'Google Home Max',
      'Chromecast Audio',
      'JBL Link Speaker',
    ]) {
      final d = CastDevice(id: model, name: model, model: model);
      expect(castDeviceIsSpeaker(d), isTrue, reason: model);
      expect(castDeviceIcon(d), OffbeatIcons.speaker);
    }
    for (final model in [
      'Chromecast',
      'Chromecast with Google TV',
      'Google Nest Hub',
      'Google Nest Hub Max',
      'BRAVIA 4K',
      null,
    ]) {
      final d = CastDevice(id: '$model', name: 'x', model: model);
      expect(castDeviceIsSpeaker(d), isFalse, reason: '$model');
      expect(castDeviceIcon(d), OffbeatIcons.tv);
    }
    expect(
      castRowText(l10n, const CastRow(_speaker, CastRowState.idle)),
      'Wi-Fi speaker',
    );
    expect(castRowText(l10n, const CastRow(_tv, CastRowState.idle)), 'Cast');
    expect(
      castRowText(l10n, const CastRow(_tv, CastRowState.disconnecting)),
      'Disconnecting…',
    );
  });
}
