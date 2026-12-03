import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/track_time.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import 'library_parts.dart';
import 'select_mode.dart';
import 'song_artwork.dart';
import 'display_names.dart';

// What both modes' Select mode draw (S-75 `B-S75-SelectMode`; WI-046): the
// top bar (leave, count, Select all), the title with the selected length,
// the checkbox rows and the bulk bar where the dock was. The layouts
// (`simple/`, `studio/`) choose sizes; the wiring is
// `select_mode_page.dart`.

/// What differs between Simple's and Studio's Select mode.
final class SelectLook {
  const SelectLook({
    required this.density,
    required this.titleStyle,
    required this.barShape,
    required this.lengths,
  });

  /// Row height and sleeve size.
  final OffbeatRowDensity density;

  /// The title's type (Studio: display-m, `T.dm`).
  final TextStyle titleStyle;

  /// The bulk bar's outline: each mode's dock's.
  final OutlinedBorder barShape;

  /// Each song's length at the end of its row (Studio).
  final bool lengths;
}

/// What Select mode shows and what its taps do; [SelectModePage] fills it.
final class SelectModeData {
  const SelectModeData({
    required this.title,
    required this.items,
    required this.selection,
    required this.actions,
    required this.onLeave,
    required this.onToggle,
    required this.onSelectAll,
    required this.artworkOf,
    this.revealKey,
  });

  /// The list's name ("Monday, gently", "Songs", "Add songs").
  final String title;

  /// The rows; null while they load.
  final List<SelectItem>? items;
  final SongSelection selection;

  /// The bulk bar's actions, in order.
  final List<SelectBarAction> actions;
  final VoidCallback onLeave;
  final ValueChanged<SelectItem> onToggle;

  /// Select all, or Select none once all are selected.
  final VoidCallback onSelectAll;
  final LibraryArtworkOf artworkOf;

  /// The row scrolled to once the rows load (the long-pressed song).
  final String? revealKey;
}

/// One action of the bulk bar: an icon over its name (`micro` at 600),
/// off ([onPressed] null) while nothing is selected. [selected]: drawn
/// liked (the heart in the accent, `design-direction.md` §2.2). [danger]:
/// drawn in `danger` (`B-S75`'s Remove).
final class SelectBarAction {
  const SelectBarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.isLink = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  /// Opens another screen (Add to playlist's sheet).
  final bool isLink;

  /// Takes something away (Remove): icon and name in `danger`.
  final bool danger;
}

/// The top bar (`height: 48px; padding: 0 12px 0 8px`): "Leave select
/// mode" (x), the count in label type (`text-1`, tabular), "Select all"
/// (label, `text-2`; "Select none" once everything is selected).
class SelectTopBar extends StatelessWidget {
  const SelectTopBar({super.key, required this.data});

  final SelectModeData data;

  /// The bar's height (the design's 48).
  static const double height = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final items = data.items ?? const <SelectItem>[];
    final all = data.selection.coversAll(items);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: OffbeatSpacing.s8,
          end: OffbeatSpacing.s12,
        ),
        child: Row(
          children: [
            OffbeatIconButton(
              icon: OffbeatIcons.x,
              semanticLabel: l10n.selectLeave,
              color: t.text1,
              onPressed: data.onLeave,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.selectCount(data.selection.countIn(items)),
                  textAlign: TextAlign.center,
                  style: OffbeatType.label
                      .copyWith(color: t.text1)
                      .withTabularFigures(),
                ),
              ),
            ),
            OffbeatPressable(
              onPressed: items.isEmpty ? null : data.onSelectAll,
              semanticLabel: all ? l10n.selectNone : l10n.selectAll,
              excludeChildSemantics: true,
              builder: (context, states) => FocusRing(
                visible: states.contains(WidgetState.focused),
                child: AnimatedContainer(
                  duration: OffbeatMotion.micro,
                  constraints: const BoxConstraints(
                    minHeight: OffbeatPressable.minTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.s8,
                  ),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: states.contains(WidgetState.pressed)
                        ? colors.pressedSurface
                        : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    all ? l10n.selectNone : l10n.selectAll,
                    style: OffbeatType.label.copyWith(color: t.text2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The title (`padding: 6px 20px 12px; gap: 2px`) and the selected songs'
/// length under it (label at 400, `text-2`, tabular).
class SelectTitle extends StatelessWidget {
  const SelectTitle({super.key, required this.data, required this.look});

  final SelectModeData data;
  final SelectLook look;

  /// Above, beside and below the block.
  static const EdgeInsets padding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    6,
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s12,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final items = data.items ?? const <SelectItem>[];
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              data.title,
              style: look.titleStyle.copyWith(color: t.text1),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.selectLength(
              selectLengthText(data.selection.lengthIn(items), l10n),
            ),
            style: OffbeatType.label
                .copyWith(fontWeight: FontWeight.w400, color: t.text2)
                .withTabularFigures(),
          ),
        ],
      ),
    );
  }
}

/// A song as a checkbox (`min-height: 52px; padding: 0 20px 0 12px; gap:
/// 12px`): the mark in a 36 px column (a ticked circle in `text-1` once
/// selected, an empty one in `text-3`), the sleeve, title and artist, and
/// in Studio the length. A selected row sits on `surface-2`. The design
/// draws the mark and the row's tint in the accent, which
/// `design-direction.md` §2.2 does not allow there (as Add to playlist's
/// ticks, WI-035).
class SelectRow extends StatelessWidget {
  const SelectRow({
    super.key,
    required this.item,
    required this.selected,
    required this.look,
    required this.artworkOf,
    required this.onToggle,
  });

  final SelectItem item;
  final bool selected;
  final SelectLook look;
  final LibraryArtworkOf artworkOf;
  final VoidCallback onToggle;

  /// The mark's column and its circle.
  static const double markWidth = 36;
  static const double markSize = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final track = item.track;
    return OffbeatPressable(
      onPressed: onToggle,
      checked: selected,
      semanticLabel: l10n.selectSongRow(
        track.title,
        displayArtist(track.artist, l10n),
      ),
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: BoxConstraints(minHeight: look.density.rowHeight),
          padding: const EdgeInsetsDirectional.only(
            start: OffbeatSpacing.s12,
            end: OffbeatSpacing.screenMargin,
          ),
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : selected
              ? t.surface2
              : Colors.transparent,
          child: Row(
            children: [
              SizedBox(
                width: markWidth,
                height: OffbeatPressable.minTarget,
                child: Center(
                  child: OffbeatIcon(
                    selected ? OffbeatIcons.circleCheck : OffbeatIcons.circle,
                    size: markSize,
                    color: selected ? t.text1 : t.text3,
                  ),
                ),
              ),
              const SizedBox(width: OffbeatSpacing.s12),
              OffbeatArtwork(
                image: songArtwork(track, artworkOf),
                size: look.density.sleeveSize,
              ),
              const SizedBox(width: OffbeatSpacing.s12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: OffbeatSpacing.s4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OffbeatType.bodyL.copyWith(color: t.text1),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        displayArtist(track.artist, l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OffbeatType.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: t.text2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (look.lengths) ...[
                const SizedBox(width: OffbeatSpacing.s12),
                Text(
                  formatTrackTime(track.duration),
                  style: OffbeatType.label
                      .copyWith(fontWeight: FontWeight.w400, color: t.text2)
                      .withTabularFigures(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The bulk bar where the dock was (`role=toolbar`; `left/right: 12px;
/// bottom: 22px; padding: 4px 6px`), on the dock's surface
/// ([OffbeatDockSurface], the mode's dock outline): the actions side by
/// side, each 60 tall.
class SelectBar extends StatelessWidget {
  const SelectBar({
    super.key,
    required this.actions,
    required this.count,
    required this.shape,
  });

  final List<SelectBarAction> actions;

  /// How many songs are selected (the toolbar's name).
  final int count;
  final OutlinedBorder shape;

  /// Space from the screen's sides.
  static const double sideMargin = OffbeatSpacing.s12;

  /// An action's height.
  static const double actionHeight = 60;

  /// The bar's inside padding.
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 6,
    vertical: OffbeatSpacing.s4,
  );

  /// Space the list leaves below its last row (the artboard's 110 px of
  /// bottom padding, 22 of it the bar's margin).
  static const double listClearance = 110 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.selectActions(count),
      child: OffbeatDockSurface(
        shape: shape,
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              for (final action in actions)
                Expanded(child: _SelectBarButton(action: action)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectBarButton extends StatelessWidget {
  const _SelectBarButton({required this.action});

  final SelectBarAction action;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final on = action.onPressed != null;
    final color = !on
        ? t.text3
        : action.selected
        ? colors.accent
        : action.danger
        ? t.danger
        : t.text1;
    return OffbeatPressable(
      onPressed: action.onPressed,
      semanticLabel: action.label,
      isLink: action.isLink,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: SelectBar.actionHeight),
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SelectBar.actionHeight / 2),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OffbeatIcon(
                action.icon,
                size: 22,
                color: color,
                filled: action.selected,
              ),
              const SizedBox(height: OffbeatSpacing.s4),
              Text(
                action.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: OffbeatType.micro.copyWith(
                  fontWeight: FontWeight.w600,
                  color: action.selected && on ? t.text1 : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Select mode's screen in [look]: the top bar, then the title and the
/// rows (a spinner while they load) scrolling under it, and the bulk bar
/// over the bottom, raised above a taller system navigation bar as the
/// docks are. The top bar stays (the artboard scrolls it with the list):
/// leaving, the count and Select all stay in reach in a long list. Once
/// the rows load, a [SelectModeData.revealKey] row below the bar's top is
/// scrolled to (near the top: rows are at least the density's height), so
/// the long-pressed song shows; one already in view stays where it is.
class SelectModeScaffold extends StatefulWidget {
  const SelectModeScaffold({super.key, required this.data, required this.look});

  final SelectModeData data;
  final SelectLook look;

  @override
  State<SelectModeScaffold> createState() => _SelectModeScaffoldState();
}

class _SelectModeScaffoldState extends State<SelectModeScaffold> {
  final ScrollController _scroll = ScrollController();
  bool _revealed = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reveal(List<SelectItem> items) {
    _revealed = true;
    final key = widget.data.revealKey;
    if (key == null) return;
    final index = items.indexWhere((item) => item.key == key);
    if (index <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      final rowHeight = widget.look.density.rowHeight;
      // Already in view above the bar (the title's height counted as two
      // rows): no scroll, so the title stays.
      final clear =
          position.viewportDimension -
          OffbeatDockGeometry.bottomOf(context) -
          SelectBar.listClearance;
      if ((index + 3) * rowHeight <= clear) return;
      _scroll.jumpTo(
        (index * rowHeight).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final look = widget.look;
    final t = ControlColors.of(context).tokens;
    final items = data.items;
    if (items != null && !_revealed) _reveal(items);
    final bottom = OffbeatDockGeometry.bottomOf(context);
    return Material(
      color: t.bg,
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: MediaQuery.paddingOf(context).top),
                SelectTopBar(data: data),
                Expanded(
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverToBoxAdapter(
                        child: SelectTitle(data: data, look: look),
                      ),
                      if (items == null)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(OffbeatSpacing.s32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        )
                      else
                        SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, i) {
                            final item = items[i];
                            return SelectRow(
                              key: ValueKey(item.key),
                              item: item,
                              selected: data.selection.contains(item.key),
                              look: look,
                              artworkOf: data.artworkOf,
                              onToggle: () => data.onToggle(item),
                            );
                          },
                        ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: bottom + SelectBar.listClearance,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: SelectBar.sideMargin,
            right: SelectBar.sideMargin,
            bottom: bottom,
            child: SelectBar(
              actions: data.actions,
              count: data.selection.countIn(items ?? const []),
              shape: look.barShape,
            ),
          ),
        ],
      ),
    );
  }
}
