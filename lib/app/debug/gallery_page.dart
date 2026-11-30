import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/accent/accent_palette.dart';
import '../../design/accent/animated_accent.dart';
import '../../design/components/controls/controls.dart';
import '../../design/components/music/music.dart';
import '../../design/icons/offbeat_icon.dart';
import '../../design/icons/offbeat_icons.dart';
import '../../design/theme/offbeat_theme.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../l10n/app_localizations.dart';

/// The component gallery (WI-018): every control (WI-017) and music
/// component (WI-018) in the dark or light theme, with the accent of the
/// artboards' "playing" album (Low Tide Radio). Debug builds only: the
/// router adds its route behind `kDebugMode`.
///
/// Open a section and theme directly with the query, for example
/// `/debug/gallery?section=rows&theme=light` (`flutter run --route …`).
///
/// The track titles, artists and sleeves are the design's fictional sample
/// data (`design/gen/data.js`); the sleeves are painted in code. The
/// gallery's own headings are developer copy and are not localised; the
/// components' copy comes from `app_en.arb` as in the app.
class GalleryPage extends StatefulWidget {
  const GalleryPage({
    super.key,
    this.initialSection = GallerySection.buttons,
    this.initialBrightness = Brightness.dark,
  });

  /// Reads `section` (a [GallerySection] name) and `theme` (`dark` or
  /// `light`) from [uri]; unknown values fall back to the defaults.
  factory GalleryPage.fromUri(Uri uri, {Key? key}) {
    final q = uri.queryParameters;
    return GalleryPage(
      key: key,
      initialSection: GallerySection.values.firstWhere(
        (s) => s.name == q['section'],
        orElse: () => GallerySection.buttons,
      ),
      initialBrightness: q['theme'] == 'light'
          ? Brightness.light
          : Brightness.dark,
    );
  }

  /// Route location (debug builds only).
  static const String location = '/debug/gallery';

  final GallerySection initialSection;
  final Brightness initialBrightness;

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

/// One screen of the gallery.
enum GallerySection {
  buttons('Buttons'),
  settings('Settings'),
  fields('Fields'),
  rows('Rows'),
  collections('Collections'),
  playback('Playback'),
  surfaces('Surfaces');

  const GallerySection(this.label);

  /// Chip label.
  final String label;
}

/// The accent of the artboards' "playing" album, Low Tide Radio
/// (`design-direction.md` §2.3; fictional sample data).
const AccentPalette galleryAccent = AccentPalette(
  accentDark: Color(0xFFF2C9A0),
  accentLight: Color(0xFF7A4A12),
  glow: Color(0xFF0E2A30),
  dataTone: Color(0xFFC8925A),
  onAccent: Color(0xFF1B1505),
);

class _GalleryPageState extends State<GalleryPage> {
  late GallerySection _section = widget.initialSection;
  late Brightness _brightness = widget.initialBrightness;

  @override
  Widget build(BuildContext context) {
    final base = _brightness == Brightness.dark
        ? OffbeatTheme.dark
        : OffbeatTheme.light;
    return Theme(
      data: themeWithAccent(base, galleryAccent),
      child: Builder(
        builder: (context) {
          final c = Theme.of(context).extension<OffbeatColors>()!;
          final dark = _brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: c.bg,
              body: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OffbeatTopBar(
                      onBack: Navigator.of(context).canPop()
                          ? () => Navigator.of(context).maybePop()
                          : null,
                      title: 'Component gallery',
                    ),
                    OffbeatChipRow(
                      chips: [
                        for (final s in GallerySection.values)
                          OffbeatChip(
                            key: ValueKey('gallery-section-${s.name}'),
                            label: s.label,
                            selected: s == _section,
                            onPressed: () => setState(() => _section = s),
                          ),
                      ],
                    ),
                    const SizedBox(height: OffbeatSpacing.s4),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: OffbeatSpacing.screenMargin,
                      ),
                      child: OffbeatSegmentedControl<Brightness>(
                        semanticLabel: 'Theme',
                        segments: const [
                          OffbeatSegment(Brightness.dark, 'Dark'),
                          OffbeatSegment(Brightness.light, 'Light'),
                        ],
                        selected: _brightness,
                        onChanged: (b) => setState(() => _brightness = b),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        key: PageStorageKey(_section),
                        padding: EdgeInsets.only(
                          bottom:
                              OffbeatSpacing.s40 +
                              MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        children: [
                          switch (_section) {
                            GallerySection.buttons => const _Buttons(),
                            GallerySection.settings => const _Settings(),
                            GallerySection.fields => const _Fields(),
                            GallerySection.rows => const _Rows(),
                            GallerySection.collections => const _Collections(),
                            GallerySection.playback => const _Playback(),
                            GallerySection.surfaces => const _Surfaces(),
                          },
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sections

/// A gallery heading: label type in `text-2` (the Foundations artboard's
/// sub-headings: 28 above, 12 below).
class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.top = 28});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        top,
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s12,
      ),
      child: Text(text, style: OffbeatType.label.copyWith(color: c.text2)),
    );
  }
}

/// [children] in a wrapping row at the screen margin.
class _Strip extends StatelessWidget {
  const _Strip({required this.children, this.spacing = 12});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: Wrap(
        spacing: spacing,
        runSpacing: OffbeatSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

class _Buttons extends StatefulWidget {
  const _Buttons();

  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  bool _liked = true;
  int _chip = 0;

  @override
  Widget build(BuildContext context) {
    final c = ControlColors.of(context);
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Buttons (Foundations)', top: 20),
        _Strip(
          children: [
            OffbeatPillButton(
              label: 'Play',
              icon: OffbeatIcons.play,
              iconFilled: true,
              variant: OffbeatPillVariant.primary,
              onPressed: none,
            ),
            OffbeatPillButton(
              label: 'Shuffle',
              icon: OffbeatIcons.shuffle,
              onPressed: none,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.heart,
              semanticLabel: 'Like',
              selected: _liked,
              selectedColor: c.accent,
              onPressed: () => setState(() => _liked = !_liked),
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.ellipsis,
              semanticLabel: 'More',
              color: c.tokens.text2,
              onPressed: none,
            ),
          ],
        ),
        const SizedBox(height: OffbeatSpacing.s8),
        OffbeatChipRow(
          chips: [
            for (final (i, label) in const [
              'Playlists',
              'Albums',
              'Artists',
              'Songs',
            ].indexed)
              OffbeatChip(
                label: label,
                selected: i == _chip,
                onPressed: () => setState(() => _chip = i),
              ),
          ],
        ),
        const _Heading('Pill sizes: 52, 48, 44 (44 is drawn in a 48 target)'),
        _Strip(
          children: [
            OffbeatPillButton(
              label: 'Create',
              variant: OffbeatPillVariant.primary,
              onPressed: none,
            ),
            OffbeatPillButton(
              label: 'Shuffle',
              size: OffbeatPillSize.medium,
              onPressed: none,
            ),
            OffbeatPillButton(
              label: 'Save queue',
              icon: OffbeatIcons.listPlus,
              size: OffbeatPillSize.small,
              variant: OffbeatPillVariant.secondaryOnSheet,
              onPressed: none,
            ),
          ],
        ),
        const _Heading('Icon buttons'),
        _Strip(
          spacing: 4,
          children: [
            OffbeatIconButton(
              icon: OffbeatIcons.skipBack,
              semanticLabel: 'Previous track',
              filled: true,
              size: 52,
              iconSize: 28,
              onPressed: none,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.pause,
              semanticLabel: 'Pause',
              filled: true,
              size: 72,
              iconSize: 28,
              color: c.onPrimaryFill,
              background: c.primaryFill,
              onPressed: none,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.skipForward,
              semanticLabel: 'Next track',
              filled: true,
              size: 52,
              iconSize: 28,
              onPressed: none,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.x,
              semanticLabel: 'Clear search',
              size: 32,
              iconSize: 20,
              color: c.tokens.text2,
              background: c.tokens.surface2,
              onPressed: none,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.settings,
              semanticLabel: 'Settings',
              color: c.tokens.text2,
              onPressed: none,
            ),
          ],
        ),
        const _Heading('Links'),
        _Strip(
          spacing: 4,
          children: [
            OffbeatLinkButton(label: 'See all', onPressed: none),
            OffbeatLinkButton(label: 'Skip', onPressed: none),
            OffbeatLinkButton(label: 'Clear', onPressed: none),
          ],
        ),
        const _Heading('Disabled'),
        const _Strip(
          children: [
            OffbeatPillButton(
              label: 'Save',
              size: OffbeatPillSize.small,
              variant: OffbeatPillVariant.primary,
              onPressed: null,
            ),
            OffbeatChip(label: 'Lyrics', onPressed: null),
            OffbeatIconButton(
              icon: OffbeatIcons.share2,
              semanticLabel: 'Share',
              onPressed: null,
            ),
          ],
        ),
      ],
    );
  }
}

class _Settings extends StatefulWidget {
  const _Settings();

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  bool _studio = false;
  ThemeMode _theme = ThemeMode.dark;
  final _switches = [true, true, false];

  @override
  Widget build(BuildContext context) {
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Settings controls (A-S60)', top: 20),
        OffbeatTopBar(
          onBack: none,
          trailing: OffbeatModeSwitch(
            isStudio: _studio,
            onChanged: (v) => setState(() => _studio = v),
          ),
        ),
        const OffbeatCaption('Theme'),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: OffbeatSegmentedControl<ThemeMode>(
            semanticLabel: 'Theme',
            segments: const [
              OffbeatSegment(ThemeMode.system, 'System'),
              OffbeatSegment(ThemeMode.dark, 'Dark'),
              OffbeatSegment(ThemeMode.light, 'Light'),
            ],
            selected: _theme,
            onChanged: (m) => setState(() => _theme = m),
          ),
        ),
        const OffbeatCaption('Playback'),
        OffbeatGroup(
          children: [
            for (final (i, (label, sub)) in const [
              ('Crossfade between songs', null),
              ('Gapless playback', null),
              ('Normalise volume', 'Keeps every song at a similar loudness'),
            ].indexed)
              OffbeatSwitchRow(
                label: label,
                subtitle: sub,
                value: _switches[i],
                onChanged: (v) => setState(() => _switches[i] = v),
              ),
          ],
        ),
        const OffbeatCaption('Library'),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: 'Music folders',
              value: '2 folders',
              onTap: none,
            ),
            OffbeatNavRow(
              label: 'Scan for new music',
              value: 'Today, 6:40 pm',
              showChevron: false,
              onTap: none,
            ),
          ],
        ),
        const OffbeatCaption('About'),
        OffbeatGroup(
          children: [
            const OffbeatNavRow(label: 'Version', value: '1.0.0', onTap: null),
            OffbeatNavRow(label: 'Open-source licences', onTap: none),
          ],
        ),
      ],
    );
  }
}

class _Fields extends StatefulWidget {
  const _Fields();

  @override
  State<_Fields> createState() => _FieldsState();
}

class _FieldsState extends State<_Fields> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Top bar, search field, header, chips', top: 20),
        OffbeatTopBar(
          onBack: none,
          title: 'Track info',
          trailing: OffbeatIconButton(
            icon: OffbeatIcons.tag,
            semanticLabel: 'Edit tags',
            iconSize: 22,
            onPressed: none,
          ),
        ),
        const SizedBox(height: OffbeatSpacing.s8),
        ListenableBuilder(
          listenable: _search,
          builder: (context, _) => OffbeatTextField(
            controller: _search,
            hintText: 'Songs, artists or a lyric',
            semanticLabel: 'Search',
            trailing: _search.text.isEmpty
                ? OffbeatIconButton(
                    icon: OffbeatIcons.mic,
                    semanticLabel: 'Search by voice',
                    iconSize: 20,
                    color: t.text2,
                    onPressed: none,
                  )
                : OffbeatIconButton(
                    icon: OffbeatIcons.x,
                    semanticLabel: 'Clear search',
                    iconSize: 20,
                    color: t.text2,
                    onPressed: _search.clear,
                  ),
          ),
        ),
        OffbeatSectionHeader(
          title: 'Daily mixes',
          linkLabel: 'See all',
          onLink: none,
          top: 20,
        ),
        OffbeatChipRow(
          chips: [
            OffbeatChip(
              label: 'Folders',
              icon: OffbeatIcons.folder,
              onPressed: none,
            ),
            OffbeatChip(label: 'Commute', onPressed: none),
            OffbeatChip(label: 'Energy', onPressed: none),
            OffbeatChip(label: 'Focus', onPressed: none),
          ],
        ),
        const _Heading('Navigation rows'),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: 'Appearance',
              icon: OffbeatIcons.palette,
              value: 'Dark',
              onTap: none,
            ),
            OffbeatNavRow(
              label: 'Listening stats',
              icon: OffbeatIcons.chartNoAxesColumn,
              subtitle: 'Top artists, hours this month',
              onTap: none,
            ),
            OffbeatNavRow(
              label: 'Clear history',
              danger: true,
              showChevron: false,
              onTap: none,
            ),
            OffbeatNavRow(
              label: 'Car mode',
              icon: OffbeatIcons.car,
              enabled: false,
              onTap: none,
            ),
          ],
        ),
        const _Heading('Sheet actions'),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Row(
            children: [
              Expanded(
                child: OffbeatPillButton(
                  label: 'Cancel',
                  variant: OffbeatPillVariant.secondaryOnSheet,
                  onPressed: none,
                ),
              ),
              const SizedBox(width: OffbeatSpacing.s12),
              Expanded(
                child: OffbeatPillButton(
                  label: 'Create',
                  variant: OffbeatPillVariant.primary,
                  onPressed: none,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rows extends StatefulWidget {
  const _Rows();

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  String _current = 'Salt in the Wiring';

  @override
  Widget build(BuildContext context) {
    void none() {}
    OffbeatTrackRow row(
      _Track track, {
      OffbeatRowDensity density = OffbeatRowDensity.simple,
      OffbeatTrackLead lead = OffbeatTrackLead.artwork,
      int? index,
      OffbeatTrackTrailing trailing = OffbeatTrackTrailing.both,
      bool artwork = true,
    }) => OffbeatTrackRow(
      title: track.title,
      subtitle: track.artist,
      artwork: artwork ? SampleSleeve(track.album) : null,
      lead: lead,
      index: index,
      duration: track.duration,
      trailing: trailing,
      current: track.title == _current,
      density: density,
      onTap: () => setState(() => _current = track.title),
      onMore: none,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(
          'Artwork: 96 and 56 px sleeves, 72 px artist, placeholders',
          top: 20,
        ),
        const _Strip(
          spacing: 20,
          children: [
            OffbeatArtwork(
              image: SampleSleeve('lowtide'),
              size: 96,
              semanticLabel: 'Album cover: Low Tide Radio',
            ),
            OffbeatArtwork(image: SampleSleeve('nightbus'), size: 56),
            OffbeatArtwork.artist(image: SampleSleeve('art-mira'), size: 72),
            OffbeatArtwork(image: null, size: 56),
            OffbeatArtwork.artist(image: null, size: 56),
          ],
        ),
        const _Heading('Track rows, Simple: 60 px, 48 px sleeves (tap a row)'),
        for (final t in _tracks.take(3)) row(t),
        row(_tracks[8], trailing: OffbeatTrackTrailing.more, artwork: false),
        const _Heading('Track rows, Studio: 52 px, numbers and bars'),
        for (final (i, t) in _tracks.take(4).indexed)
          row(
            t,
            density: OffbeatRowDensity.studio,
            lead: OffbeatTrackLead.number,
            index: i + 1,
            trailing: i == 3
                ? OffbeatTrackTrailing.duration
                : OffbeatTrackTrailing.both,
          ),
        const _Heading('Up next: drag handles; no trailing'),
        for (final t in _tracks.skip(4).take(2))
          row(
            t,
            density: OffbeatRowDensity.studio,
            trailing: OffbeatTrackTrailing.drag,
          ),
        row(_tracks[9], trailing: OffbeatTrackTrailing.none),
      ],
    );
  }
}

class _Collections extends StatelessWidget {
  const _Collections();

  @override
  Widget build(BuildContext context) {
    void none() {}
    const tiles = [
      ('lowtide', 'Low Tide Radio'),
      ('liked', 'Liked songs'),
      ('mix-monday', 'Monday, gently'),
      ('nightbus', 'Night Bus to Nowhere'),
      ('kitchen', 'Kitchen Dancing'),
      ('mix-drive', 'Long drive'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const OffbeatSectionHeader(title: 'Jump back in', top: 20),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Column(
            children: [
              for (var r = 0; r < tiles.length; r += 2) ...[
                if (r > 0) const SizedBox(height: OffbeatSpacing.s8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = r; i < r + 2; i++) ...[
                      if (i > r) const SizedBox(width: OffbeatSpacing.s8),
                      Expanded(
                        child: OffbeatTile(
                          label: tiles[i].$2,
                          artwork: SampleSleeve(tiles[i].$1),
                          onTap: none,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        OffbeatShelf(
          title: 'Made for you',
          children: [
            for (final (id, title, sub) in const [
              ('mix-monday', 'Monday, gently', 'Soft, slow starts'),
              ('mix-rain', 'Rain on the window', 'For grey skies'),
              ('mix-late', 'Late shift', 'After midnight'),
            ])
              OffbeatCard(
                title: title,
                subtitle: sub,
                artwork: SampleSleeve(id),
                onTap: none,
              ),
          ],
        ),
        OffbeatShelf(
          title: 'New for you',
          linkLabel: 'See all',
          onLink: none,
          headerTop: 20,
          children: [
            for (final (id, title, sub) in const [
              ('velvet', 'Velvet Static', 'Riya Fontaine'),
              ('smallhours', 'Small Hours', 'Okonkwo Bell'),
              ('tinroof', 'Tin Roof Rain', 'Little Ember Choir'),
            ])
              OffbeatCard(
                title: title,
                subtitle: sub,
                artwork: SampleSleeve(id),
                size: 132,
                onTap: none,
              ),
          ],
        ),
        OffbeatShelf(
          title: 'Artists',
          headerTop: 20,
          children: [
            for (final (id, name) in const [
              ('art-mira', 'Mira Solanke'),
              ('art-juno', 'Juno Varela'),
              ('art-asha', 'Asha & The Offbeats'),
              ('art-brass', 'Brass Monsoon'),
            ])
              OffbeatCard(
                title: name,
                artwork: SampleSleeve(id),
                size: 112,
                round: true,
                onTap: none,
              ),
          ],
        ),
      ],
    );
  }
}

class _Playback extends StatefulWidget {
  const _Playback();

  @override
  State<_Playback> createState() => _PlaybackState();
}

class _PlaybackState extends State<_Playback> {
  static const _length = Duration(minutes: 3, seconds: 42);
  Duration _position = const Duration(minutes: 1, seconds: 24);
  String _log = 'Drag or tap the seek bar';
  bool _playing = true;

  @override
  Widget build(BuildContext context) {
    final c = ControlColors.of(context).tokens;
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Row and seek bar (Foundations)', top: 20),
        for (final t in _tracks.take(3).toList()..removeAt(1))
          OffbeatTrackRow(
            title: t.title,
            subtitle: t.artist,
            artwork: SampleSleeve(t.album),
            duration: t.duration,
            trailing: OffbeatTrackTrailing.both,
            current: t == _tracks.first,
            playing: _playing,
            onTap: none,
            onMore: none,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: OffbeatSeekBar(
            position: _position,
            duration: _length,
            onChangeStart: (d) =>
                setState(() => _log = 'Start ${formatTrackTime(d)}'),
            onChanged: (d) => setState(
              () => _log = '${_log.split(' → ').first} → ${formatTrackTime(d)}',
            ),
            onChangeEnd: (d) => setState(() {
              _position = d;
              _log = '$_log (end)';
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s8,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: Text(_log, style: OffbeatType.micro.copyWith(color: c.text3)),
        ),
        const _Heading(
          'Dock disc: playing (38 %), paused, track changed (2 %)',
        ),
        _Strip(
          spacing: 16,
          children: [
            OffbeatDisc(
              artwork: const SampleSleeve('lowtide'),
              progress: 0.38,
              playing: _playing,
              title: 'Salt in the Wiring',
              artist: 'Mira Solanke',
              onTap: none,
            ),
            OffbeatDisc(
              artwork: const SampleSleeve('lowtide'),
              progress: 0.38,
              playing: false,
              title: 'Salt in the Wiring',
              artist: 'Mira Solanke',
              onTap: none,
            ),
            OffbeatDisc(
              artwork: const SampleSleeve('nightbus'),
              progress: 0.02,
              playing: _playing,
              title: 'Night Bus to Nowhere',
              artist: 'Juno Varela',
              onTap: none,
            ),
            OffbeatDisc(
              artwork: null,
              progress: 0,
              playing: _playing,
              title: 'Night Bus to Nowhere',
              artist: 'Juno Varela',
              size: 64,
              onTap: none,
            ),
          ],
        ),
        const _Heading('Equalizer bars: 16 px, paused, 24 px'),
        _Strip(
          spacing: 24,
          children: [
            OffbeatEqBars(playing: _playing),
            const OffbeatEqBars(playing: false),
            OffbeatEqBars(playing: _playing, size: 24),
          ],
        ),
        const SizedBox(height: OffbeatSpacing.s24),
        OffbeatGroup(
          children: [
            OffbeatSwitchRow(
              label: 'Playing',
              subtitle: 'Turns the discs and moves the bars',
              value: _playing,
              onChanged: (v) => setState(() => _playing = v),
            ),
          ],
        ),
      ],
    );
  }
}

class _Surfaces extends StatelessWidget {
  const _Surfaces();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = ControlColors.of(context).tokens;
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Glow behind a detail header', top: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 240),
          child: OffbeatGlow(
            child: Padding(
              padding: const EdgeInsets.all(OffbeatSpacing.screenMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OffbeatArtwork(
                    image: SampleSleeve('lowtide'),
                    size: 120,
                  ),
                  const SizedBox(height: OffbeatSpacing.s16),
                  Text(
                    'Low Tide Radio',
                    style: OffbeatType.displayM.copyWith(color: c.text1),
                  ),
                  const SizedBox(height: OffbeatSpacing.s4),
                  Text(
                    'Mira Solanke · 2025',
                    style: OffbeatType.body.copyWith(color: c.text2),
                  ),
                ],
              ),
            ),
          ),
        ),
        const _Heading('Sheet over a scrim (scroll it: the header frosts)'),
        SizedBox(
          height: 400,
          child: Stack(
            children: [
              // The screen behind the sheet: clipped, not scrollable.
              Positioned.fill(
                child: ExcludeSemantics(
                  child: ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final t in _tracks.take(5))
                        OffbeatTrackRow(
                          title: t.title,
                          subtitle: t.artist,
                          artwork: SampleSleeve(t.album),
                          trailing: OffbeatTrackTrailing.none,
                        ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(child: ColoredBox(color: c.scrim)),
              Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: OffbeatSheet.slivers(
                    semanticLabel: 'Track options',
                    bottomPadding: OffbeatSpacing.s16,
                    header: _SheetHeader(onClose: none),
                    slivers: [
                      SliverList.list(
                        children: [
                          for (final (icon, label) in const [
                            (OffbeatIcons.listStart, 'Play next'),
                            (OffbeatIcons.listPlus, 'Add to queue'),
                            (OffbeatIcons.circlePlus, 'Add to playlist'),
                            (OffbeatIcons.disc3, 'Go to album'),
                            (OffbeatIcons.user, 'Go to artist'),
                            (OffbeatIcons.moon, 'Sleep timer'),
                            (OffbeatIcons.circleArrowDown, 'Download'),
                            (OffbeatIcons.info, 'Track info'),
                            (OffbeatIcons.tag, 'Edit tags'),
                          ])
                            OffbeatListRow(
                              title: label,
                              density: OffbeatRowDensity.studio,
                              lead: OffbeatIcon(icon, size: 22, color: c.text2),
                              onTap: none,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const _Heading('Empty state (S-72)'),
        OffbeatEmptyState(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          title: l10n.emptyLibraryTitle,
          body: l10n.emptyLibraryBody,
          actions: [
            OffbeatPillButton(
              label: l10n.emptyLibraryFind,
              variant: OffbeatPillVariant.primary,
              isLink: true,
              onPressed: none,
            ),
            OffbeatPillButton(
              label: l10n.emptyLibraryScan,
              icon: OffbeatIcons.folderOpen,
              onPressed: none,
            ),
          ],
        ),
        const _Heading('Error state'),
        OffbeatEmptyState.error(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          title: l10n.errorStateTitle,
          body: l10n.errorStateBody,
          actions: [
            OffbeatPillButton(
              label: l10n.errorStateRetry,
              icon: OffbeatIcons.refreshCw,
              onPressed: none,
            ),
          ],
        ),
        const _Heading('Fade under a dock (Simple: 150 px)'),
        SizedBox(
          height: 200,
          child: Stack(
            children: [
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final t in _tracks.skip(2).take(4))
                    OffbeatTrackRow(
                      title: t.title,
                      subtitle: t.artist,
                      artwork: SampleSleeve(t.album),
                      trailing: OffbeatTrackTrailing.none,
                    ),
                ],
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: OffbeatFade(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Header of the sample sheet (S-34): the track, and a close button.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = ControlColors.of(context).tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 10, 14),
      child: Row(
        children: [
          const OffbeatArtwork(image: SampleSleeve('lowtide'), size: 48),
          const SizedBox(width: OffbeatSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Harbour Lights, Off',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.bodyL.copyWith(color: c.text1),
                ),
                Text(
                  'Mira Solanke',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.text2,
                  ),
                ),
              ],
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: 'Close',
            iconSize: 20,
            color: c.text2,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sample data: the design's fictional catalogue (`design/gen/data.js`).

@immutable
class _Track {
  const _Track(this.title, this.artist, this.album, this.duration);

  final String title;
  final String artist;
  final String album;
  final Duration duration;
}

Duration _d(int m, int s) => Duration(minutes: m, seconds: s);

final List<_Track> _tracks = [
  _Track('Salt in the Wiring', 'Mira Solanke', 'lowtide', _d(3, 42)),
  _Track('Low Tide Radio', 'Mira Solanke', 'lowtide', _d(4, 5)),
  _Track('Harbour Lights, Off', 'Mira Solanke', 'lowtide', _d(3, 18)),
  _Track('Gulls Over the Car Park', 'Mira Solanke', 'lowtide', _d(2, 57)),
  _Track('Paper Lanterns', 'The Slow Tuesdays', 'lanterns', _d(3, 33)),
  _Track('Night Bus to Nowhere', 'Juno Varela', 'nightbus', _d(4, 12)),
  _Track('Second Summer', 'Brass Monsoon', 'summer', _d(3, 1)),
  _Track('Kitchen Dancing', 'Asha & The Offbeats', 'kitchen', _d(2, 48)),
  _Track('Small Hours', 'Okonkwo Bell', 'smallhours', _d(4, 38)),
  _Track('Marine Drive, 2 a.m.', 'Kavya Meridian', 'marine', _d(3, 47)),
];

/// A sample sleeve from the design's catalogue, painted in code: two
/// colours and a geometric pattern (`design/gen/sleeves.js`, on a 512 grid).
/// Unknown ids paint a plain square.
@immutable
class SampleSleeve extends ImageProvider<SampleSleeve> {
  const SampleSleeve(this.id);

  final String id;

  /// Edge of the painted image in pixels.
  static const int pixels = 256;

  @override
  Future<SampleSleeve> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    SampleSleeve key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    SynchronousFuture(ImageInfo(image: _paint(key.id))),
  );

  static ui.Image _paint(String id) {
    final (a, b, pattern) = _sleeves[id] ?? (0xFF35302B, 0xFF988F84, 'none');
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixels / 512);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 512, 512),
      Paint()..color = Color(a),
    );
    final fb = Paint()..color = Color(b);
    final fa = Paint()..color = Color(a);
    switch (pattern) {
      case 'sun':
        canvas.drawCircle(const Offset(338, 186), 112, fb);
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(
            Rect.fromLTWH(
              i.isOdd ? 96 : 0,
              352 + i * 44.0,
              i.isOdd ? 416 : 380,
              22,
            ),
            fb,
          );
        }
      case 'dots':
        for (var r = 0; r < 4; r++) {
          for (var col = 0; col < 4; col++) {
            final x = 88 + col * 112 + (r.isOdd ? 56 : 0);
            if (x > 470) continue;
            final centre = Offset(x.toDouble(), 88 + r * 112.0);
            if (r == 1 && col == 2) {
              canvas.drawCircle(
                centre,
                34,
                Paint()
                  ..color = Color(b)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 12,
              );
            } else {
              canvas.drawCircle(centre, 40, fb);
            }
          }
        }
      case 'diag':
        canvas
          ..save()
          ..translate(256, 256)
          ..rotate(32 * math.pi / 180)
          ..translate(-256, -256);
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(Rect.fromLTWH(-200 + i * 150.0, -120, 64, 800), fb);
        }
        canvas
          ..restore()
          ..drawCircle(const Offset(150, 372), 74, fa)
          ..drawCircle(const Offset(150, 372), 40, fb);
      case 'halves':
        canvas
          ..drawArc(
            const Rect.fromLTWH(76, 106, 300, 300),
            math.pi,
            math.pi,
            true,
            fb,
          )
          ..drawArc(
            const Rect.fromLTWH(136, 106, 300, 300),
            0,
            math.pi,
            true,
            Paint()..color = Color(b).withValues(alpha: 0.55),
          )
          ..drawRect(const Rect.fromLTWH(76, 250, 360, 12), fa);
      case 'checker':
        for (var r = 0; r < 4; r++) {
          for (var col = -1; col < 4; col++) {
            if ((r + col) % 2 == 0) {
              canvas.drawRect(
                Rect.fromLTWH(
                  col * 128.0 + (r.isOdd ? 32 : 0),
                  r * 128.0,
                  128,
                  128,
                ),
                fb,
              );
            }
          }
        }
      case 'arcs':
        for (final (i, radius) in const [420.0, 330.0, 240.0, 150.0].indexed) {
          canvas.drawCircle(const Offset(0, 512), radius, i.isOdd ? fa : fb);
        }
        canvas.drawCircle(const Offset(398, 118), 42, fb);
      case 'bars':
        for (final (x, h) in const [
          (56.0, 250.0),
          (136.0, 400.0),
          (216.0, 170.0),
          (296.0, 330.0),
          (376.0, 90.0),
        ]) {
          canvas.drawRect(Rect.fromLTWH(x, 512 - h - 56, 56, h), fb);
        }
        canvas.drawRect(const Rect.fromLTWH(56, 56, 176, 20), fb);
      case 'crescent':
        canvas
          ..drawCircle(const Offset(256, 256), 150, fb)
          ..drawCircle(const Offset(318, 214), 132, fa)
          ..drawCircle(const Offset(398, 392), 16, fb);
      case 'horizon':
        canvas
          ..drawRect(const Rect.fromLTWH(0, 300, 512, 212), fb)
          ..drawArc(
            const Rect.fromLTWH(146, 190, 220, 220),
            math.pi,
            math.pi,
            true,
            fb,
          );
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(186 - i * 40.0, 336 + i * 44.0, 140 + i * 80.0, 14),
            fa,
          );
        }
      case 'heart':
        canvas.drawPath(
          Path()
            ..moveTo(256, 396)
            ..cubicTo(120, 300, 96, 220, 150, 170)
            ..cubicTo(196, 128, 240, 150, 256, 186)
            ..cubicTo(272, 150, 316, 128, 362, 170)
            ..cubicTo(416, 220, 392, 300, 256, 396)
            ..close(),
          fb,
        );
      case 'person':
        canvas
          ..drawCircle(const Offset(256, 200), 92, fb)
          ..drawArc(
            const Rect.fromLTWH(76, 332, 360, 360),
            math.pi,
            math.pi,
            true,
            fb,
          );
      case 'waves':
        final stroke = Paint()
          ..color = Color(b)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 5; i++) {
          final y = 130 + i * 70.0;
          canvas.drawPath(
            Path()
              ..moveTo(-20, y)
              ..quadraticBezierTo(76, y - 60, 172, y)
              ..quadraticBezierTo(268, y + 60, 364, y)
              ..quadraticBezierTo(460, y - 60, 556, y),
            stroke..strokeWidth = i == 2 ? 30 : 16,
          );
        }
      case 'rain':
        for (var r = 0; r < 6; r++) {
          for (var col = 0; col < 6; col++) {
            final x = 40 + col * 84.0 + (r.isOdd ? 42 : 0);
            final y = 36 + r * 82.0;
            canvas
              ..save()
              ..translate(47 + col * 84.0, 60 + r * 82.0)
              ..rotate(18 * math.pi / 180)
              ..translate(-(47 + col * 84.0), -(60 + r * 82.0))
              ..drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, y, 14, (r + col) % 3 == 0 ? 58 : 34),
                  const Radius.circular(7),
                ),
                fb,
              )
              ..restore();
          }
        }
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(pixels, pixels);
    } finally {
      picture.dispose();
    }
  }

  /// Colours (a, b) and pattern of each sample sleeve (`data.js`).
  static const Map<String, (int, int, String)> _sleeves = {
    'lowtide': (0xFF0F4C5C, 0xFFF2D0A4, 'sun'),
    'lanterns': (0xFFE4572E, 0xFFF7EBD5, 'dots'),
    'nightbus': (0xFF2B3FD6, 0xFFFFB8D1, 'diag'),
    'summer': (0xFFE3A72F, 0xFF1D2A5B, 'halves'),
    'kitchen': (0xFF1F5B3A, 0xFFF6E27F, 'checker'),
    'velvet': (0xFF6B1E2E, 0xFFF3B6B6, 'waves'),
    'tinroof': (0xFF3A4A54, 0xFFBEE9D7, 'rain'),
    'smallhours': (0xFF1A1A1A, 0xFFC7B6FF, 'crescent'),
    'marine': (0xFF0B3954, 0xFFFF8C7A, 'horizon'),
    'mix-monday': (0xFFF3B6B6, 0xFF14213D, 'arcs'),
    'mix-rain': (0xFFBEE9D7, 0xFF0F4C5C, 'rain'),
    'mix-late': (0xFFC7B6FF, 0xFF1A1A1A, 'bars'),
    'mix-drive': (0xFFFCA311, 0xFF5B2A6E, 'diag'),
    'liked': (0xFFF2C14E, 0xFF1B1505, 'heart'),
    'art-mira': (0xFFF2D0A4, 0xFF0F4C5C, 'person'),
    'art-juno': (0xFFFFB8D1, 0xFF2B3FD6, 'person'),
    'art-brass': (0xFF1D2A5B, 0xFFE3A72F, 'person'),
    'art-asha': (0xFFF6E27F, 0xFF1F5B3A, 'person'),
  };

  @override
  bool operator ==(Object other) => other is SampleSleeve && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
