// WI-045 session 1: comparison render of `B-S24-Folders`: the real Studio
// view on the artboard's 390 × 844 phone with the artboard's sample folder
// (Phone › Music › Albums: five folders, two files), the Low Tide accent,
// the bundled fonts and Studio's dock on the Library tab. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-045/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_folders_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-045';

const FoldersViewData _albums = FoldersViewData(
  title: 'Albums',
  crumbs: ['Phone', 'Music', 'Albums'],
  summary: '5 folders, 2 songs',
  included: true,
  entries: [
    FoldersFolderEntry(
      title: 'Low Tide Radio',
      subtitle: 'Mira Solanke, 8 songs',
    ),
    FoldersFolderEntry(
      title: 'Night Bus to Nowhere',
      subtitle: 'Juno Varela, 11 songs',
    ),
    FoldersFolderEntry(
      title: 'Second Summer',
      subtitle: 'Brass Monsoon, 9 songs',
    ),
    FoldersFolderEntry(
      title: 'Paper Lanterns',
      subtitle: 'The Slow Tuesdays, 10 songs',
    ),
    FoldersFolderEntry(title: 'Demos', subtitle: '3 songs'),
    FoldersFileEntry(
      title: 'chai-at-midnight-demo.flac',
      subtitle: 'FLAC, 28.4 MB',
    ),
    FoldersFileEntry(title: 'voice-memo-idea.m4a', subtitle: 'AAC, 1.1 MB'),
  ],
);

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S24-Folders', (tester) async {
    void noop() {}
    await captureArtboard(
      tester,
      'B-S24-Folders',
      AppMode.studio,
      StudioFoldersView(
        data: _albums,
        actions: FoldersActions(
          onBack: noop,
          onScan: noop,
          onPlay: noop,
          onInclude: (_) {},
        ),
      ),
      directory: _directory,
      tab: ShellTab.library,
      check: () {
        expect(find.text('Play folder'), findsOneWidget);
        expect(find.text('5 folders, 2 songs'), findsOneWidget);
        expect(find.text('chai-at-midnight-demo.flac'), findsOneWidget);
      },
    );
  });
}
