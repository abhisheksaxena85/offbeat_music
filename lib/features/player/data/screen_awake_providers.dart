import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/screen_awake.dart';
import 'channel_screen_awake.dart';

part 'screen_awake_providers.g.dart';

// Car mode keeps the screen on while it is open (WI-044, S-40).

@Riverpod(keepAlive: true)
ScreenAwake screenAwake(Ref ref) => ChannelScreenAwake();
