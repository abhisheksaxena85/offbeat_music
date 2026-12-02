import 'package:flutter/material.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/motion.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import 'control_colors.dart';

/// Text field (`kit.js` `K.field`): a 52 px `surface-1` input with input
/// corners (16), a 20 px icon at the left (search by default) and an
/// optional trailing action ("Clear search", "Search by voice"). The
/// hairline turns to the accent while it has focus.
///
/// The screen margin is part of it ([margin], 20 by default), as in the
/// design.
class OffbeatTextField extends StatefulWidget {
  const OffbeatTextField({
    super.key,
    required this.hintText,
    this.semanticLabel,
    this.controller,
    this.focusNode,
    this.icon = OffbeatIcons.search,
    this.trailing,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.search,
    this.autofocus = false,
    this.enabled = true,
    this.margin = const EdgeInsets.symmetric(
      horizontal: OffbeatSpacing.screenMargin,
    ),
  });

  /// Placeholder ("Songs, artists or a lyric").
  final String hintText;

  /// Accessible name ("Search"); [hintText] when null.
  final String? semanticLabel;

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final IconData icon;

  /// A 48 px action at the right end, usually an `OffbeatIconButton`.
  final Widget? trailing;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool autofocus;
  final bool enabled;
  final EdgeInsets margin;

  static const double height = 52;

  /// Space above and below the text line inside the input, so the input
  /// (what takes the tap and what TalkBack outlines) fills the box inside
  /// its hairline (50 of the 52 px) rather than the 22 px line (WI-051,
  /// audit A1: at least 48 × 48). More lines or a larger text scale grow it.
  static double get textPadding =>
      (height -
          2 * const BorderSide().width -
          OffbeatType.bodyL.fontSize! * OffbeatType.bodyL.height!) /
      2;
  static const double iconSize = 20;
  static const double iconGap = 10;
  static const double sidePadding = 16;

  /// Right padding with a trailing action: its target reaches into the
  /// padding (`kit.js`: `margin-right: -12px` with a 44 px button). 2 with a
  /// 48 px target, so the 44 px circle sits where the design draws it.
  static const double sidePaddingWithTrailing = 2;

  @override
  State<OffbeatTextField> createState() => _OffbeatTextFieldState();
}

class _OffbeatTextFieldState extends State<OffbeatTextField> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(OffbeatTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocus);
      _focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final focused = _focusNode.hasFocus;
    final field = AnimatedContainer(
      duration: OffbeatMotion.micro,
      constraints: const BoxConstraints(minHeight: OffbeatTextField.height),
      padding: EdgeInsets.only(
        left: OffbeatTextField.sidePadding,
        right: widget.trailing == null
            ? OffbeatTextField.sidePadding
            : OffbeatTextField.sidePaddingWithTrailing,
      ),
      decoration: ShapeDecoration(
        color: t.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OffbeatRadii.input),
          side: BorderSide(color: focused ? colors.accent : t.line),
        ),
      ),
      child: Row(
        children: [
          OffbeatIcon(
            widget.icon,
            size: OffbeatTextField.iconSize,
            color: t.text2,
          ),
          const SizedBox(width: OffbeatTextField.iconGap),
          Expanded(
            // Merged, so the text field node itself carries the name.
            child: MergeSemantics(
              child: Semantics(
                label: widget.semanticLabel ?? widget.hintText,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  textInputAction: widget.textInputAction,
                  cursorColor: t.text1,
                  style: OffbeatType.bodyL.copyWith(color: t.text1),
                  decoration:
                      InputDecoration.collapsed(
                        hintText: widget.hintText,
                        hintStyle: OffbeatType.bodyL.copyWith(color: t.text2),
                      ).copyWith(
                        contentPadding: EdgeInsets.symmetric(
                          vertical: OffbeatTextField.textPadding,
                        ),
                      ),
                ),
              ),
            ),
          ),
          ?widget.trailing,
        ],
      ),
    );
    return Padding(
      padding: widget.margin,
      child: widget.enabled
          ? field
          : Opacity(opacity: ControlColors.disabledOpacity, child: field),
    );
  }
}
