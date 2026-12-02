import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/output_switcher.dart';
import '../domain/output_volume.dart';
import 'channel_output_switcher.dart';
import 'channel_output_volume.dart';

part 'output_volume_providers.g.dart';

// The Output sheet's volume (WI-044, S-37): the phone's media volume, not
// the player's own (that one carries normalise, ducking and the sleep
// timer's fade, WI-038 / WI-042). And its "Choose another device": Android's
// output switcher (session 2).

@Riverpod(keepAlive: true)
OutputVolumeControl outputVolumeControl(Ref ref) => ChannelOutputVolume();

/// The phone's media volume now and on every change; loading until the
/// plugin first answers. Not retried: a plugin that fails keeps failing
/// (the slider stays disabled); the sheet reads it afresh when it opens
/// again.
@Riverpod(retry: _noRetry)
Stream<OutputVolume> outputVolume(Ref ref) =>
    ref.watch(outputVolumeControlProvider).watch();

Duration? _noRetry(int retryCount, Object error) => null;

@Riverpod(keepAlive: true)
OutputSwitcher outputSwitcher(Ref ref) => ChannelOutputSwitcher();
