import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// The Lucide icons the design uses (`design-direction.md` §5), from the
/// `flutter_lucide` font (Lucide 1.84.0, the release the design generator
/// renders with; icons ISC, package MIT). ADR-007, chosen in WI-017.
///
/// Features use these names, not `LucideIcons` directly, so the set the app
/// draws stays the set the artboards draw. Names are the Lucide names in
/// lower camel case (`chevron-left` is [chevronLeft]). Draw them with
/// `OffbeatIcon`, which also paints the filled shapes of §5.
abstract final class OffbeatIcons {
  static const IconData arrowUpDown = LucideIcons.arrow_up_down;
  static const IconData audioLines = LucideIcons.audio_lines;
  static const IconData blend = LucideIcons.blend;
  static const IconData car = LucideIcons.car;
  static const IconData chartNoAxesColumn = LucideIcons.chart_no_axes_column;
  static const IconData check = LucideIcons.check;
  static const IconData chevronDown = LucideIcons.chevron_down;
  static const IconData chevronLeft = LucideIcons.chevron_left;
  static const IconData chevronRight = LucideIcons.chevron_right;
  static const IconData chevronUp = LucideIcons.chevron_up;
  static const IconData circle = LucideIcons.circle;
  static const IconData circleArrowDown = LucideIcons.circle_arrow_down;
  static const IconData circleCheck = LucideIcons.circle_check;
  static const IconData circlePlus = LucideIcons.circle_plus;
  static const IconData clock = LucideIcons.clock;
  static const IconData disc3 = LucideIcons.disc_3;
  static const IconData ellipsis = LucideIcons.ellipsis;
  static const IconData fileMusic = LucideIcons.file_music;
  static const IconData folder = LucideIcons.folder;
  static const IconData folderOpen = LucideIcons.folder_open;
  static const IconData gauge = LucideIcons.gauge;
  static const IconData gripVertical = LucideIcons.grip_vertical;
  static const IconData headphones = LucideIcons.headphones;
  static const IconData heart = LucideIcons.heart;
  static const IconData house = LucideIcons.house;
  static const IconData image = LucideIcons.image;
  static const IconData info = LucideIcons.info;
  static const IconData keyRound = LucideIcons.key_round;
  static const IconData languages = LucideIcons.languages;
  static const IconData layoutGrid = LucideIcons.layout_grid;
  static const IconData library = LucideIcons.library;
  static const IconData listChecks = LucideIcons.list_checks;
  static const IconData listMusic = LucideIcons.list_music;
  static const IconData listPlus = LucideIcons.list_plus;
  static const IconData listStart = LucideIcons.list_start;
  static const IconData mic = LucideIcons.mic;
  static const IconData micVocal = LucideIcons.mic_vocal;
  static const IconData minus = LucideIcons.minus;
  static const IconData moon = LucideIcons.moon;
  static const IconData palette = LucideIcons.palette;
  static const IconData pause = LucideIcons.pause;
  static const IconData pin = LucideIcons.pin;
  static const IconData play = LucideIcons.play;
  static const IconData plus = LucideIcons.plus;
  static const IconData refreshCw = LucideIcons.refresh_cw;
  static const IconData repeat = LucideIcons.repeat;
  static const IconData search = LucideIcons.search;
  static const IconData settings = LucideIcons.settings;
  static const IconData share2 = LucideIcons.share_2;
  static const IconData shuffle = LucideIcons.shuffle;
  static const IconData skipBack = LucideIcons.skip_back;
  static const IconData skipForward = LucideIcons.skip_forward;
  static const IconData slidersVertical = LucideIcons.sliders_vertical;
  static const IconData smartphone = LucideIcons.smartphone;
  static const IconData speaker = LucideIcons.speaker;
  static const IconData tag = LucideIcons.tag;
  static const IconData trash = LucideIcons.trash;
  static const IconData tv = LucideIcons.tv;
  static const IconData user = LucideIcons.user;
  static const IconData volume1 = LucideIcons.volume_1;
  static const IconData volume2 = LucideIcons.volume_2;
  static const IconData wifiOff = LucideIcons.wifi_off;
  static const IconData x = LucideIcons.x;

  /// Every icon above by its Lucide name (`chevron-left`), in name order.
  static const Map<String, IconData> byName = {
    'arrow-up-down': arrowUpDown,
    'audio-lines': audioLines,
    'blend': blend,
    'car': car,
    'chart-no-axes-column': chartNoAxesColumn,
    'check': check,
    'chevron-down': chevronDown,
    'chevron-left': chevronLeft,
    'chevron-right': chevronRight,
    'chevron-up': chevronUp,
    'circle': circle,
    'circle-arrow-down': circleArrowDown,
    'circle-check': circleCheck,
    'circle-plus': circlePlus,
    'clock': clock,
    'disc-3': disc3,
    'ellipsis': ellipsis,
    'file-music': fileMusic,
    'folder': folder,
    'folder-open': folderOpen,
    'gauge': gauge,
    'grip-vertical': gripVertical,
    'headphones': headphones,
    'heart': heart,
    'house': house,
    'image': image,
    'info': info,
    'key-round': keyRound,
    'languages': languages,
    'layout-grid': layoutGrid,
    'library': library,
    'list-checks': listChecks,
    'list-music': listMusic,
    'list-plus': listPlus,
    'list-start': listStart,
    'mic': mic,
    'mic-vocal': micVocal,
    'minus': minus,
    'moon': moon,
    'palette': palette,
    'pause': pause,
    'pin': pin,
    'play': play,
    'plus': plus,
    'refresh-cw': refreshCw,
    'repeat': repeat,
    'search': search,
    'settings': settings,
    'share-2': share2,
    'shuffle': shuffle,
    'skip-back': skipBack,
    'skip-forward': skipForward,
    'sliders-vertical': slidersVertical,
    'smartphone': smartphone,
    'speaker': speaker,
    'tag': tag,
    'trash': trash,
    'tv': tv,
    'user': user,
    'volume-1': volume1,
    'volume-2': volume2,
    'wifi-off': wifiOff,
    'x': x,
  };
}
