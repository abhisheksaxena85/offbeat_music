// Lyrics as lines to show while a song plays (WI-036: Studio's lyric
// preview on Now Playing; the Lyrics sheet, S-33, follows them in WI-037).
// Pure Dart.

/// One line of lyrics; [at] is when it starts (null for unsynced lyrics).
final class LyricLine {
  const LyricLine(this.text, {this.at});

  final String text;
  final Duration? at;

  @override
  bool operator ==(Object other) =>
      other is LyricLine && other.text == text && other.at == at;

  @override
  int get hashCode => Object.hash(text, at);

  @override
  String toString() => 'LyricLine($at, $text)';
}

/// A song's lyrics as lines: synced (LRC, in time order) or plain.
final class LyricLines {
  const LyricLines._(this.lines, {required this.synced});

  /// No lyrics.
  static const LyricLines none = LyricLines._([], synced: false);

  /// Plain text: its non-blank lines, trimmed.
  factory LyricLines.plain(String text) => LyricLines._([
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) LyricLine(line.trim()),
  ], synced: false);

  /// LRC source: every line with one or more time tags (`[mm:ss]`,
  /// `[mm:ss.xx]`, `[mm:ss:xx]`) becomes a line at each tag, sorted by time
  /// (stable); `[offset:±ms]` shifts them all (positive = earlier, as in
  /// LRC), wherever it stands. Metadata tags (`[ar:…]`) and untimed lines
  /// are left out; lines with a tag but no words (instrumental breaks) are
  /// kept as empty lines so the line before them stops being current.
  ///
  /// Malformed input (WI-037): a line whose leading tags include a broken
  /// time (`[00:75]`, `[0x:10]`, `[00:10`) is dropped; word timings of
  /// enhanced LRC (`<00:12.34>`) are taken out of the words; a byte-order
  /// mark and Windows line ends are ignored; an offset that is not a whole
  /// number is ignored. A source with no timed line at all is read as plain
  /// lyrics (its lines that are not tags).
  factory LyricLines.lrc(String source) {
    var offset = Duration.zero;
    final lines = <LyricLine>[];
    final untimed = <String>[];
    for (final raw in source.split('\n')) {
      final line = raw.replaceAll('\uFEFF', '').trim();
      final offsetMatch = _offsetTag.firstMatch(line);
      if (offsetMatch != null) {
        final ms = int.tryParse(offsetMatch.group(1)!);
        if (ms != null) offset = Duration(milliseconds: ms);
        continue;
      }
      final times = <Duration>[];
      var rest = line;
      while (true) {
        final match = _timeTag.matchAsPrefix(rest);
        if (match == null) break;
        final at = _timeOf(match);
        if (at == null) break;
        times.add(at);
        rest = rest.substring(match.end);
      }
      if (_brokenTimeTag.matchAsPrefix(rest) != null) continue;
      if (times.isEmpty) {
        if (line.isNotEmpty && _anyTag.matchAsPrefix(line) == null) {
          untimed.add(_withoutWordTimes(line));
        }
        continue;
      }
      final text = _withoutWordTimes(rest);
      for (final at in times) {
        lines.add(LyricLine(text, at: at));
      }
    }
    if (lines.isEmpty) return LyricLines.plain(untimed.join('\n'));
    final indexed = lines.indexed.toList()
      ..sort((a, b) {
        final byTime = a.$2.at!.compareTo(b.$2.at!);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return LyricLines._([
      for (final (_, line) in indexed)
        LyricLine(line.text, at: _atLeastZero(line.at! - offset)),
    ], synced: true);
  }

  final List<LyricLine> lines;

  /// Whether the lines carry times.
  final bool synced;

  bool get isEmpty => lines.every((line) => line.text.isEmpty);

  /// The index of the line sung at [position]: the last line starting at or
  /// before it (null before the first, or for plain lyrics).
  int? currentIndex(Duration position) {
    if (!synced) return null;
    int? found;
    for (final (i, line) in lines.indexed) {
      if (line.at! > position) break;
      found = i;
    }
    return found;
  }

  /// What a one-line preview shows at [position]: the current line of synced
  /// lyrics (the first line with words before the song reaches it, and the
  /// last line with words during an instrumental break), or the first line
  /// of plain lyrics; null when there are no words at all.
  String? previewAt(Duration position) {
    if (isEmpty) return null;
    final index = currentIndex(position);
    if (index == null) return lines.firstWhere((l) => l.text.isNotEmpty).text;
    for (var i = index; i >= 0; i--) {
      if (lines[i].text.isNotEmpty) return lines[i].text;
    }
    return lines.firstWhere((l) => l.text.isNotEmpty).text;
  }

  static final RegExp _timeTag = RegExp(
    r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]',
  );

  /// A tag that starts like a time but is not a valid one.
  static final RegExp _brokenTimeTag = RegExp(r'\[\s*\d*\s*:\s*\d');

  /// Any leading `[…]` tag (metadata such as `[ar:…]`).
  static final RegExp _anyTag = RegExp(r'\[[^\]]*\]');

  /// Enhanced LRC's word timings (`<00:12.34>`).
  static final RegExp _wordTime = RegExp(r'<\d{1,3}:\d{2}(?:[.:]\d{1,3})?>');

  static String _withoutWordTimes(String text) =>
      text.replaceAll(_wordTime, '').replaceAll(RegExp(r'\s+'), ' ').trim();

  static final RegExp _offsetTag = RegExp(
    r'^\[offset:\s*([+-]?\d+)\s*\]$',
    caseSensitive: false,
  );

  /// The time of a tag; null when its seconds are 60 or more.
  static Duration? _timeOf(Match match) {
    final seconds = int.parse(match.group(2)!);
    if (seconds >= 60) return null;
    final fraction = match.group(3);
    final ms = fraction == null
        ? 0
        : int.parse(fraction.padRight(3, '0').substring(0, 3));
    return Duration(
      minutes: int.parse(match.group(1)!),
      seconds: seconds,
      milliseconds: ms,
    );
  }

  static Duration _atLeastZero(Duration d) =>
      d < Duration.zero ? Duration.zero : d;
}
