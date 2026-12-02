import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../studio/studio_playlist_editor_view.dart';
import 'library_parts.dart';

// The sheets a Smart playlist rule part opens (S-52; WI-047): a list of
// choices with a tick on the current one, and the fields of a Year or
// Plays rule. `B-S52` draws the parts as menus (a chevron) but not what
// they open; these are the Library's sort sheet and the playlist name
// sheet's parts.

/// One choice of a [SmartChoiceSheet].
final class SmartChoice<T> {
  const SmartChoice(this.value, this.label);

  final T value;
  final String label;
}

/// A sheet named [title] listing [choices], [selected] ticked; a tap
/// chooses ([onChoose]) and the caller closes the sheet.
class SmartChoiceSheet<T> extends StatelessWidget {
  const SmartChoiceSheet({
    super.key,
    required this.title,
    required this.choices,
    required this.selected,
    required this.onChoose,
  });

  final String title;
  final List<SmartChoice<T>> choices;
  final T? selected;
  final ValueChanged<T> onChoose;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return OffbeatSheet.slivers(
      semanticLabel: title,
      header: Padding(
        padding: LibrarySortSheet.headerPadding,
        child: Semantics(
          header: true,
          child: Text(title, style: OffbeatType.title.copyWith(color: c.text1)),
        ),
      ),
      slivers: [
        SliverList.list(
          children: [
            for (final choice in choices)
              LibrarySheetItem(
                label: choice.label,
                selected: choice.value == selected,
                onPressed: () => onChoose(choice.value),
                trailing: choice.value == selected
                    ? OffbeatIcon(
                        OffbeatIcons.check,
                        size: LibrarySheetItem.iconSize,
                        color: c.text1,
                      )
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// One number field of a [SmartNumbersSheet].
final class SmartNumberField {
  const SmartNumberField({
    required this.label,
    required this.initial,
    required this.maxLength,
  });

  final String label;
  final String initial;
  final int maxLength;
}

/// A sheet named [title] with number [fields] side by side, Cancel and
/// Done. Done passes the texts to [onDone], which returns null when they
/// are taken (the caller closes the sheet) or the error to show under the
/// fields.
class SmartNumbersSheet extends StatefulWidget {
  const SmartNumbersSheet({
    super.key,
    required this.title,
    required this.fields,
    required this.onDone,
  });

  final String title;
  final List<SmartNumberField> fields;
  final String? Function(List<String> texts) onDone;

  @override
  State<SmartNumbersSheet> createState() => _SmartNumbersSheetState();
}

class _SmartNumbersSheetState extends State<SmartNumbersSheet> {
  late final List<TextEditingController> _texts = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];
  String? _error;

  @override
  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    super.dispose();
  }

  void _done() {
    final error = widget.onDone([for (final text in _texts) text.text]);
    if (error != null) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: OffbeatSheet(
        semanticLabel: widget.title,
        bottomPadding: OffbeatSpacing.s32,
        header: Padding(
          padding: LibrarySortSheet.headerPadding,
          child: Semantics(
            header: true,
            child: Text(
              widget.title,
              style: OffbeatType.title.copyWith(color: c.text1),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.fields.length; i++) ...[
                    if (i > 0) const SizedBox(width: OffbeatSpacing.s12),
                    Expanded(
                      child: PlaylistLabelledField(
                        label: widget.fields[i].label,
                        controller: _texts[i],
                        maxLength: widget.fields[i].maxLength,
                        autofocus: i == 0,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                      ),
                    ),
                  ],
                ],
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: OffbeatSpacing.s8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: OffbeatType.label.copyWith(color: c.danger),
                    ),
                  ),
                ),
              const SizedBox(height: OffbeatSpacing.s16),
              Row(
                children: [
                  Expanded(
                    child: OffbeatPillButton(
                      label: l10n.smartCancel,
                      variant: OffbeatPillVariant.secondaryOnSheet,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OffbeatPillButton(
                      label: l10n.smartDone,
                      variant: OffbeatPillVariant.primary,
                      onPressed: _done,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
