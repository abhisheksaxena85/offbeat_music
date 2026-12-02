/// How a Library list is ordered (S-13: Studio's sort button; Simple mode
/// has no sort control and uses [LibraryList.defaultSort]).
///
/// Text is compared by [sortKeyOf] (case and Latin accents ignored). Every
/// order ends with the item's id, so equal items always come out the same
/// way.
enum LibrarySort {
  /// Most recently played first; items never played follow, newest added
  /// first. Playlists: most recently changed first (a play does not record
  /// the playlist it came from).
  recent,

  /// Title or name, A to Z.
  alphabetical,

  /// Artist A to Z, then album; songs then by disc, track number and title,
  /// albums by title. Songs and albums only.
  artist,

  /// Newest first: a song's date added, an album's or artist's newest
  /// track, a playlist's creation.
  dateAdded,
}

/// The sortable lists of the Library (S-13 type chips). Stored by `name`
/// with their [LibrarySort] (WI-040), so neither enum's names may change.
enum LibraryList {
  playlists,
  albums,
  artists,
  songs;

  /// The orders this list offers, in menu order.
  List<LibrarySort> get sorts => switch (this) {
    LibraryList.albums || LibraryList.songs => LibrarySort.values,
    LibraryList.playlists || LibraryList.artists => const [
      LibrarySort.recent,
      LibrarySort.alphabetical,
      LibrarySort.dateAdded,
    ],
  };

  /// The order shown before the person picks one: recent first, which is
  /// newest added first until something has been played.
  LibrarySort get defaultSort => LibrarySort.recent;

  /// Throws [ArgumentError] when this list does not offer [sort].
  void checkSort(LibrarySort sort) {
    if (!sorts.contains(sort)) {
      throw ArgumentError.value(sort, 'sort', 'Not offered for $name');
    }
  }
}

/// How Studio's Library lays its list out (S-13 grid toggle). Simple's
/// Library always lists. Stored by `name` (WI-040), so the names must not
/// change.
enum LibraryLayout { list, grid }

/// [text] in the form Library lists compare: trimmed, lower case, Latin
/// accents removed ("Élan" sorts with "elan", between "Echo" and "Fable").
/// Scripts without case or accents compare as written.
String sortKeyOf(String text) {
  final lower = text.trim().toLowerCase();
  if (_isAscii(lower)) return lower; // Nothing to fold (most titles).
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final folded = _folded[rune];
    if (folded != null) {
      buffer.write(folded);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

bool _isAscii(String text) {
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) > 0x7F) return false;
  }
  return true;
}

// Lower-case Latin-1 Supplement and Latin Extended-A letters → base letters.
final Map<int, String> _folded = () {
  const pairs = <String, String>{
    'àáâãäåāăą': 'a',
    'æ': 'ae',
    'çćĉċč': 'c',
    'ďđ': 'd',
    'èéêëēĕėęě': 'e',
    'ĝğġģ': 'g',
    'ĥħ': 'h',
    'ìíîïĩīĭįı': 'i',
    'ĳ': 'ij',
    'ĵ': 'j',
    'ķ': 'k',
    'ĺļľŀł': 'l',
    'ñńņňŉ': 'n',
    'òóôõöøōŏő': 'o',
    'œ': 'oe',
    'ŕŗř': 'r',
    'śŝşšß': 's',
    'ţťŧ': 't',
    'ùúûüũūŭůűų': 'u',
    'ŵ': 'w',
    'ýÿŷ': 'y',
    'źżž': 'z',
    'þ': 'th',
    'ð': 'd',
  };
  return {
    for (final MapEntry(key: letters, value: base) in pairs.entries)
      for (final rune in letters.runes) rune: rune == 0xDF ? 'ss' : base,
  };
}();

/// Compares two texts by [sortKeyOf], then as written (so "abba" and "ABBA"
/// still have a fixed order).
int compareText(String a, String b) {
  final byKey = sortKeyOf(a).compareTo(sortKeyOf(b));
  return byKey != 0 ? byKey : a.compareTo(b);
}

/// [compareText] for one sort: keys are computed once per text.
final class TextOrder {
  final Map<String, String> _keys = {};

  int call(String a, String b) {
    final byKey = (_keys[a] ??= sortKeyOf(
      a,
    )).compareTo(_keys[b] ??= sortKeyOf(b));
    return byKey != 0 ? byKey : a.compareTo(b);
  }
}
