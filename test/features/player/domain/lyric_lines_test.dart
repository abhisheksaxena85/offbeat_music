// LyricLines (WI-036): LRC and plain lyrics as lines, and the line a
// one-line preview shows at a position. Fictional lyrics.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/lyric_lines.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  group('LRC', () {
    test('timed lines in time order; metadata and untimed lines left out', () {
      final lyrics = LyricLines.lrc('''
[ar:Test Artist]
[ti:Test Song]
[00:12.50]Second line
[00:01.00]First line
not timed
[01:02:3]Third line''');
      expect(lyrics.synced, isTrue);
      expect(lyrics.lines, [
        LyricLine('First line', at: s(1)),
        LyricLine('Second line', at: s(12.5)),
        LyricLine('Third line', at: s(62.3)),
      ]);
    });

    test('a line with several tags repeats at each; equal times keep their '
        'order', () {
      final lyrics = LyricLines.lrc(
        '[00:10][00:30]Chorus\n[00:20]Verse\n[00:30]After',
      );
      expect(lyrics.lines.map((l) => (l.at, l.text)), [
        (s(10), 'Chorus'),
        (s(20), 'Verse'),
        (s(30), 'Chorus'),
        (s(30), 'After'),
      ]);
    });

    test('[offset] moves every line earlier (positive) or later, never '
        'below zero', () {
      expect(LyricLines.lrc('[offset:+500]\n[00:00.20]A\n[00:02]B').lines, [
        const LyricLine('A', at: Duration.zero),
        LyricLine('B', at: s(1.5)),
      ]);
      expect(
        LyricLines.lrc('[offset:-250]\n[00:01]A').lines.single.at,
        s(1.25),
      );
    });

    test('current line: the last one started; none before the first', () {
      final lyrics = LyricLines.lrc('[00:05]A\n[00:10]B\n[00:20]C');
      expect(lyrics.currentIndex(s(4.99)), isNull);
      expect(lyrics.currentIndex(s(5)), 0);
      expect(lyrics.currentIndex(s(19.9)), 1);
      expect(lyrics.currentIndex(s(300)), 2);
    });

    test('preview: the first words before the song reaches them, the last '
        'words through an instrumental break', () {
      final lyrics = LyricLines.lrc('[00:05]A\n[00:10]\n[00:20]C');
      expect(lyrics.previewAt(Duration.zero), 'A');
      expect(lyrics.previewAt(s(6)), 'A');
      expect(lyrics.previewAt(s(12)), 'A', reason: 'break: keeps A');
      expect(lyrics.previewAt(s(21)), 'C');
    });
  });

  group('plain', () {
    test('non-blank lines, trimmed; no times, no current line', () {
      final lyrics = LyricLines.plain('  One  \n\n Two\n');
      expect(lyrics.synced, isFalse);
      expect(lyrics.lines, const [LyricLine('One'), LyricLine('Two')]);
      expect(lyrics.currentIndex(s(30)), isNull);
      expect(lyrics.previewAt(s(30)), 'One');
    });
  });

  test('none and lyrics without words preview nothing', () {
    expect(LyricLines.none.isEmpty, isTrue);
    expect(LyricLines.none.previewAt(Duration.zero), isNull);
    expect(LyricLines.lrc('[00:01]\n[00:02]').previewAt(s(3)), isNull);
    expect(LyricLines.plain('   ').previewAt(Duration.zero), isNull);
  });
}
