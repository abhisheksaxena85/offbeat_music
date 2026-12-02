import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/text_field.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/playlist_editor.dart';

/// Studio's New / Edit playlist (S-63 `B-S63-NewPlaylist`), WI-035: a bar
/// with "Close without saving", the screen's name and Create (Save when
/// editing, off while the name is blank); the 96 px cover with "Change
/// cover" ("Made from your songs" while the cover is the songs' mosaic);
/// then the Name and Description fields.
///
/// Left out: "Let friends add songs" and "Download to this phone"
/// (ADR-008: no accounts, no streaming), and "Add a few songs" (not in
/// WI-035's scope: songs are added with Add to playlist, S-35).
///
/// Draws only; [PlaylistEditorPage] owns the text and the saving.
class StudioPlaylistEditorView extends StatelessWidget {
  const StudioPlaylistEditorView({
    super.key,
    required this.editing,
    required this.cover,
    required this.coverIsMosaic,
    required this.name,
    required this.description,
    required this.canSave,
    required this.onClose,
    required this.onSave,
    required this.onChangeCover,
    this.error,
  });

  /// Editing a playlist (Save) rather than making one (Create).
  final bool editing;
  final Widget cover;

  /// The cover is made from the songs (no picture chosen).
  final bool coverIsMosaic;
  final TextEditingController name;
  final TextEditingController description;
  final bool canSave;
  final VoidCallback onClose;
  final VoidCallback onSave;
  final VoidCallback onChangeCover;

  /// What went wrong saving or picking, shown under the fields.
  final String? error;

  /// The cover's edge.
  static const double coverSize = 96;

  /// The bottom padding of the artboard (no dock drawn there) less the
  /// dock's margin; the dock floats over this screen in the app.
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    // A Material of its own: the text fields need one.
    return Material(
      color: t.bg,
      child: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
        ),
        children: [
          SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: OffbeatSpacing.s8,
                end: OffbeatSpacing.s12,
              ),
              child: Row(
                children: [
                  OffbeatIconButton(
                    icon: OffbeatIcons.x,
                    semanticLabel: l10n.playlistCloseWithoutSaving,
                    color: t.text1,
                    onPressed: onClose,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        editing
                            ? l10n.playlistEditTitle
                            : l10n.playlistNewTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OffbeatType.label.copyWith(color: t.text1),
                      ),
                    ),
                  ),
                  OffbeatPillButton(
                    label: editing ? l10n.playlistSave : l10n.playlistCreate,
                    variant: OffbeatPillVariant.primary,
                    size: OffbeatPillSize.small,
                    onPressed: canSave ? onSave : null,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              14,
              OffbeatSpacing.screenMargin,
              0,
            ),
            child: Row(
              children: [
                cover,
                const SizedBox(width: OffbeatSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OffbeatPillButton(
                        label: l10n.playlistChangeCover,
                        icon: OffbeatIcons.image,
                        size: OffbeatPillSize.small,
                        onPressed: onChangeCover,
                      ),
                      if (coverIsMosaic) ...[
                        const SizedBox(height: OffbeatSpacing.s8),
                        Text(
                          l10n.playlistCoverFromSongs,
                          style: OffbeatType.label.copyWith(
                            fontWeight: FontWeight.w400,
                            color: t.text2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              OffbeatSpacing.s20,
              OffbeatSpacing.screenMargin,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PlaylistLabelledField(
                  label: l10n.playlistNameLabel,
                  controller: name,
                  maxLength: PlaylistEditing.nameMaxLength,
                  autofocus: !editing,
                ),
                const SizedBox(height: 14),
                PlaylistLabelledField(
                  label: l10n.playlistDescriptionLabel,
                  controller: description,
                  maxLength: PlaylistEditing.descriptionMaxLength,
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: OffbeatType.label.copyWith(color: t.danger),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled field (`input` in `gen/s_studio.js`): [label] in label type
/// and `text-2`, 6 px above a 52 px `surface-1` input with input corners
/// and a hairline that turns to the accent while it has focus. Also the tag
/// editor's fields (S-53, WI-046): [hintText] in `text-3` while it is
/// empty, [keyboardType] (numbers for Year and Track), and [errorText] in
/// `danger` below it (the hairline turns `danger` too).
class PlaylistLabelledField extends StatefulWidget {
  const PlaylistLabelledField({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.autofocus = false,
    this.hintText,
    this.keyboardType,
    this.errorText,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final bool autofocus;
  final String? hintText;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  static const double height = 52;

  @override
  State<PlaylistLabelledField> createState() => _PlaylistLabelledFieldState();
}

class _PlaylistLabelledFieldState extends State<PlaylistLabelledField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final error = widget.errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: OffbeatType.label.copyWith(color: t.text2),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(
            minHeight: PlaylistLabelledField.height,
          ),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s16),
          decoration: ShapeDecoration(
            color: t.surface1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(OffbeatRadii.input),
              side: BorderSide(
                color: error != null
                    ? t.danger
                    : _focus.hasFocus
                    ? colors.accent
                    : t.line,
              ),
            ),
          ),
          child: Semantics(
            label: widget.label,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              maxLength: widget.maxLength,
              minLines: 1,
              maxLines: widget.keyboardType == TextInputType.number ? 1 : 3,
              keyboardType: widget.keyboardType,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.next,
              cursorColor: t.text1,
              style: OffbeatType.bodyL.copyWith(color: t.text1),
              // The input fills the 52 px box, so the whole box takes the
              // tap (WI-051, audit A1).
              decoration:
                  InputDecoration.collapsed(
                    hintText: widget.hintText,
                    hintStyle: OffbeatType.bodyL.copyWith(color: t.text3),
                  ).copyWith(
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(
                      vertical: OffbeatTextField.textPadding,
                    ),
                  ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: OffbeatType.label.copyWith(
                fontWeight: FontWeight.w400,
                color: t.danger,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
