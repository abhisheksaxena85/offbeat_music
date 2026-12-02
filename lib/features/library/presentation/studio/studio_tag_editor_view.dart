import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/tag_editor_controller.dart';
import 'studio_playlist_editor_view.dart';

/// The fields of the tag editor, owned by [TagEditorPage]'s state.
final class TagEditorFields {
  TagEditorFields()
    : title = TextEditingController(),
      artist = TextEditingController(),
      album = TextEditingController(),
      year = TextEditingController(),
      trackNumber = TextEditingController();

  final TextEditingController title;
  final TextEditingController artist;
  final TextEditingController album;
  final TextEditingController year;
  final TextEditingController trackNumber;

  /// Puts [values] in the fields.
  void fill(TagEditorValues values) {
    title.text = values.title;
    artist.text = values.artist;
    album.text = values.album;
    year.text = values.year;
    trackNumber.text = values.trackNumber;
  }

  void dispose() {
    for (final field in [title, artist, album, year, trackNumber]) {
      field.dispose();
    }
  }
}

/// What the form shows besides the fields.
final class TagEditorFormState {
  const TagEditorFormState({
    required this.hints,
    required this.artwork,
    required this.ownArtwork,
    required this.canSave,
    required this.canReset,
    this.yearError,
    this.trackNumberError,
    this.fileLine,
    this.error,
  });

  /// The file's tags, shown in a field while it is empty (an empty field
  /// goes back to them).
  final TagEditorValues hints;
  final ImageProvider? artwork;

  /// A picture chosen for the song (not the album's artwork).
  final bool ownArtwork;
  final bool canSave;
  final bool canReset;
  final String? yearError;
  final String? trackNumberError;

  /// The file's name and size.
  final String? fileLine;

  /// What went wrong saving or picking.
  final String? error;
}

/// Studio's tag editor (S-53 `B-S53-TagEditor`), WI-046: a bar with "Close
/// without saving", the screen's name and Save (off until something
/// changes); the 96 px artwork with "Change artwork" and where the artwork
/// comes from; Title, Artist, Album, then Year and Track side by side; the
/// file's name and size; "Reset to file tags" while the fields differ from
/// the file's tags.
///
/// Left out: Disc and Genre (drawn, but not tag edits ADR-005 stores; BACKLOG
/// row from WI-046).
///
/// Draws only; [TagEditorPage] owns the text and the saving. [form] null:
/// [loading], or the song is gone ([failed] false) or could not be read.
class StudioTagEditorView extends StatelessWidget {
  const StudioTagEditorView({
    super.key,
    required this.fields,
    required this.form,
    required this.onClose,
    required this.onSave,
    required this.onChangeArtwork,
    required this.onReset,
    required this.onChanged,
    this.loading = false,
    this.failed = false,
    this.onRetry,
  });

  final TagEditorFields fields;
  final TagEditorFormState? form;
  final VoidCallback onClose;
  final VoidCallback onSave;
  final VoidCallback onChangeArtwork;
  final VoidCallback onReset;
  final VoidCallback onChanged;
  final bool loading;
  final bool failed;
  final VoidCallback? onRetry;

  /// The artwork's edge.
  static const double artworkSize = 96;

  /// Space below the last line, above the bottom inset (the artboard's).
  static const double bottomSpace = 34;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final form = this.form;
    final padding = MediaQuery.paddingOf(context);
    // A Material of its own: the text fields need one.
    return Material(
      color: t.bg,
      child: ListView(
        padding: EdgeInsets.only(
          top: padding.top,
          bottom: padding.bottom + bottomSpace,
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
                    semanticLabel: l10n.tagEditorClose,
                    color: t.text1,
                    onPressed: onClose,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.tagEditorTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OffbeatType.label.copyWith(color: t.text1),
                      ),
                    ),
                  ),
                  if (form != null)
                    OffbeatPillButton(
                      label: l10n.tagEditorSave,
                      variant: OffbeatPillVariant.primary,
                      size: OffbeatPillSize.small,
                      onPressed: form.canSave ? onSave : null,
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          if (form != null)
            ..._form(context, form, l10n)
          else if (failed)
            OffbeatEmptyState.error(
              title: l10n.errorStateTitle,
              body: l10n.errorStateBody,
              actions: [
                OffbeatPillButton(
                  label: l10n.errorStateRetry,
                  onPressed: onRetry,
                ),
              ],
            )
          else if (!loading)
            OffbeatEmptyState(
              title: l10n.trackInfoGoneTitle,
              body: l10n.trackInfoGoneBody,
            ),
        ],
      ),
    );
  }

  List<Widget> _form(
    BuildContext context,
    TagEditorFormState form,
    AppLocalizations l10n,
  ) {
    final t = ControlColors.of(context).tokens;
    final caption = OffbeatType.label.copyWith(
      fontWeight: FontWeight.w400,
      color: t.text2,
    );
    void changed(String _) => onChanged();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          14,
          OffbeatSpacing.screenMargin,
          0,
        ),
        child: Row(
          children: [
            OffbeatArtwork(
              image: form.artwork,
              size: artworkSize,
              semanticLabel: l10n.tagEditorArtwork,
            ),
            const SizedBox(width: OffbeatSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OffbeatPillButton(
                    label: l10n.tagEditorChangeArtwork,
                    icon: OffbeatIcons.image,
                    size: OffbeatPillSize.small,
                    onPressed: onChangeArtwork,
                  ),
                  const SizedBox(height: OffbeatSpacing.s8),
                  Text(
                    form.ownArtwork
                        ? l10n.tagEditorArtworkChosen
                        : l10n.tagEditorArtworkFromAlbum,
                    style: caption,
                  ),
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
              label: l10n.tagEditorTitleLabel,
              controller: fields.title,
              maxLength: TagEditorValues.textMaxLength,
              hintText: form.hints.title,
              onChanged: changed,
            ),
            const SizedBox(height: 14),
            PlaylistLabelledField(
              label: l10n.tagEditorArtistLabel,
              controller: fields.artist,
              maxLength: TagEditorValues.textMaxLength,
              hintText: form.hints.artist,
              onChanged: changed,
            ),
            const SizedBox(height: 14),
            PlaylistLabelledField(
              label: l10n.tagEditorAlbumLabel,
              controller: fields.album,
              maxLength: TagEditorValues.textMaxLength,
              hintText: form.hints.album,
              onChanged: changed,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: PlaylistLabelledField(
                    label: l10n.tagEditorYearLabel,
                    controller: fields.year,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    hintText: form.hints.year,
                    errorText: form.yearError,
                    onChanged: changed,
                  ),
                ),
                const SizedBox(width: OffbeatSpacing.s12),
                Expanded(
                  child: PlaylistLabelledField(
                    label: l10n.tagEditorTrackLabel,
                    controller: fields.trackNumber,
                    maxLength: 3,
                    keyboardType: TextInputType.number,
                    hintText: form.hints.trackNumber,
                    errorText: form.trackNumberError,
                    onChanged: changed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      if (form.fileLine case final line?)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            18,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: Row(
            children: [
              Icon(OffbeatIcons.fileMusic, size: 18, color: t.text3),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption,
                ),
              ),
            ],
          ),
        ),
      if (form.canReset)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s20,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OffbeatPillButton(
              label: l10n.tagEditorReset,
              size: OffbeatPillSize.small,
              onPressed: onReset,
            ),
          ),
        ),
      if (form.error case final error?)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            14,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: OffbeatType.label.copyWith(color: t.danger),
            ),
          ),
        ),
    ];
  }
}
