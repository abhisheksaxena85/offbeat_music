import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/first_run/choose_mode_page.dart';

/// The label [name] ("Simple", "Studio") outside S-06's previews: the pill
/// of that answer. Since WI-054 the Studio preview's dock has a "Studio"
/// tab too, which is decoration (no touch, no semantics).
Finder answerLabel(String name) => find.byElementPredicate(
  (element) =>
      element.widget is Text &&
      (element.widget as Text).data == name &&
      element.findAncestorWidgetOfExactType<ModeHomePreview>() == null,
  description: 'the "$name" answer label',
);
