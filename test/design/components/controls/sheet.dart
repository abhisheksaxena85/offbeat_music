import 'package:flutter/material.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/tokens/spacing.dart';

/// Every control of WI-017 in representative states, with copy from the
/// artboards (fictional sample data). Used by the layout, accent and
/// screenshot tests.

/// Foundations artboard (`Main`), "Buttons": Play / Shuffle / Like / More
/// and the Playlists / Albums / Artists / Songs chips.
class FoundationsButtons extends StatelessWidget {
  const FoundationsButtons({super.key, this.selectedChip = true});

  final bool selectedChip;

  @override
  Widget build(BuildContext context) {
    final c = ControlColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OffbeatPillButton(
              label: 'Play',
              icon: OffbeatIcons.play,
              iconFilled: true,
              variant: OffbeatPillVariant.primary,
              onPressed: () {},
            ),
            OffbeatPillButton(
              label: 'Shuffle',
              icon: OffbeatIcons.shuffle,
              onPressed: () {},
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.heart,
              semanticLabel: 'Like',
              selected: true,
              selectedColor: c.accent,
              onPressed: () {},
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.ellipsis,
              semanticLabel: 'More',
              color: c.tokens.text2,
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: OffbeatSpacing.s8),
        Wrap(
          spacing: 8,
          children: [
            OffbeatChip(
              label: 'Playlists',
              selected: selectedChip,
              onPressed: () {},
            ),
            OffbeatChip(label: 'Albums', selected: false, onPressed: () {}),
            OffbeatChip(label: 'Artists', selected: false, onPressed: () {}),
            OffbeatChip(label: 'Songs', selected: false, onPressed: () {}),
          ],
        ),
      ],
    );
  }
}

/// Settings artboard (`A-S60-Settings`) controls: top bar with the mode
/// switch, theme segment, switch rows and navigation rows in groups.
class SettingsControls extends StatelessWidget {
  const SettingsControls({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        OffbeatTopBar(
          onBack: () {},
          trailing: OffbeatModeSwitch(isStudio: false, onChanged: (_) {}),
        ),
        const OffbeatCaption('Theme'),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: OffbeatSegmentedControl<ThemeMode>(
            segments: const [
              OffbeatSegment(ThemeMode.system, 'System'),
              OffbeatSegment(ThemeMode.dark, 'Dark'),
              OffbeatSegment(ThemeMode.light, 'Light'),
            ],
            selected: ThemeMode.dark,
            semanticLabel: 'Theme',
            onChanged: (_) {},
          ),
        ),
        const OffbeatCaption('Playback'),
        OffbeatGroup(
          children: [
            OffbeatSwitchRow(
              label: 'Crossfade between songs',
              value: true,
              onChanged: (_) {},
            ),
            OffbeatSwitchRow(
              label: 'Gapless playback',
              value: true,
              onChanged: (_) {},
            ),
            OffbeatSwitchRow(
              label: 'Normalise volume',
              subtitle: 'Keeps every song at a similar loudness',
              value: false,
              onChanged: (_) {},
            ),
          ],
        ),
        const OffbeatCaption('Library'),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: 'Music folders',
              value: '2 folders',
              onTap: () {},
            ),
            OffbeatNavRow(
              label: 'Scan for new music',
              value: 'Today, 6:40 pm',
              showChevron: false,
              onTap: () {},
            ),
          ],
        ),
        const OffbeatCaption('About'),
        OffbeatGroup(
          children: [
            const OffbeatNavRow(label: 'Version', value: '1.0.0', onTap: null),
            OffbeatNavRow(label: 'Open-source licences', onTap: () {}),
          ],
        ),
      ],
    );
  }
}

/// The rest: search field, section header with a link, top bar with a
/// title and an action, navigation rows with icons, and the disabled look.
class OtherControls extends StatelessWidget {
  const OtherControls({super.key});

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        OffbeatTopBar(
          onBack: () {},
          title: 'Track info',
          trailing: OffbeatIconButton(
            icon: OffbeatIcons.tag,
            semanticLabel: 'Edit tags',
            iconSize: 22,
            onPressed: () {},
          ),
        ),
        const SizedBox(height: OffbeatSpacing.s8),
        OffbeatTextField(
          hintText: 'Songs, artists or a lyric',
          semanticLabel: 'Search',
          trailing: OffbeatIconButton(
            icon: OffbeatIcons.mic,
            semanticLabel: 'Search by voice',
            iconSize: 20,
            color: t.text2,
            onPressed: () {},
          ),
        ),
        OffbeatSectionHeader(
          title: 'Daily mixes',
          linkLabel: 'See all',
          onLink: () {},
          top: 20,
        ),
        OffbeatChipRow(
          chips: [
            OffbeatChip(
              label: 'Folders',
              icon: OffbeatIcons.folder,
              onPressed: () {},
            ),
            OffbeatChip(label: 'Commute', onPressed: () {}),
            OffbeatChip(label: 'Energy', onPressed: () {}),
            OffbeatChip(label: 'Focus', onPressed: () {}),
          ],
        ),
        const OffbeatSectionHeader(title: 'Settings rows'),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: 'Appearance',
              icon: OffbeatIcons.palette,
              value: 'Dark',
              onTap: () {},
            ),
            OffbeatNavRow(
              label: 'Listening stats',
              icon: OffbeatIcons.chartNoAxesColumn,
              subtitle: 'Top artists, hours this month',
              onTap: () {},
            ),
            OffbeatNavRow(
              label: 'Clear history',
              danger: true,
              showChevron: false,
              onTap: () {},
            ),
            OffbeatNavRow(
              label: 'Car mode',
              icon: OffbeatIcons.car,
              enabled: false,
              onTap: () {},
            ),
          ],
        ),
        const SizedBox(height: OffbeatSpacing.s16),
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
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: OffbeatSpacing.s12),
              Expanded(
                child: OffbeatPillButton(
                  label: 'Create',
                  variant: OffbeatPillVariant.primary,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OffbeatSpacing.s12),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              const OffbeatPillButton(
                label: 'Save',
                size: OffbeatPillSize.small,
                variant: OffbeatPillVariant.primary,
                onPressed: null,
              ),
              const OffbeatChip(label: 'Lyrics', onPressed: null),
              OffbeatLinkButton(label: 'Skip', onPressed: () {}),
            ],
          ),
        ),
      ],
    );
  }
}

/// All three groups, one after the other.
class AllControls extends StatelessWidget {
  const AllControls({super.key, this.selectedChip = true});

  final bool selectedChip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(OffbeatSpacing.screenMargin),
          child: FoundationsButtons(selectedChip: selectedChip),
        ),
        const SettingsControls(),
        const OtherControls(),
        const SizedBox(height: OffbeatSpacing.s32),
      ],
    );
  }
}
