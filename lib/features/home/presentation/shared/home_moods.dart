import '../../../library/domain/library_sort.dart';

// Studio Home's mood chips (S-10, `B-S10-Home`: "For you", Focus, Energy,
// Unwind, Commute; WI-031). "For you" is Home itself; each mood opens S-23
// Genre and mood with the genres of its group. A library has no mood tags,
// so a mood is a group of genres, matched by the words of the genre tag
// (the table is also written in WI-031's work item, §7).

/// A mood chip on Studio Home, in chip order.
enum HomeMood {
  focus,
  energy,
  unwind,
  commute;

  /// The genre words of this mood ([genreFitsMood]), lower case, words
  /// separated by one space, "&" written "and".
  List<String> get genreWords => switch (this) {
    focus => const [
      'ambient',
      'classical',
      'modern classical',
      'instrumental',
      'piano',
      'lo fi',
      'lofi',
      'post rock',
      'soundtrack',
      'score',
      'minimal',
      'new age',
      'chillhop',
    ],
    energy => const [
      'rock',
      'metal',
      'punk',
      'hardcore',
      'electronic',
      'electronica',
      'edm',
      'dance',
      'house',
      'techno',
      'trance',
      'drum and bass',
      'dnb',
      'dubstep',
      'hip hop',
      'hiphop',
      'rap',
      'trap',
      'grime',
      'funk',
      'disco',
      'workout',
    ],
    unwind => const [
      'acoustic',
      'folk',
      'singer songwriter',
      'chill',
      'chillout',
      'downtempo',
      'soul',
      'r and b',
      'rnb',
      'blues',
      'jazz',
      'bossa nova',
      'reggae',
      'lounge',
      'easy listening',
    ],
    commute => const [
      'indie',
      'alternative',
      'pop',
      'synthpop',
      'britpop',
      'kpop',
      'k pop',
      'j pop',
      'new wave',
      'hip hop',
      'hiphop',
      'r and b',
      'rnb',
      'latin',
      'reggaeton',
      'afrobeat',
      'afrobeats',
      'world',
      'country',
    ],
  };
}

/// [genre] as the mood table compares it: case and Latin accents folded
/// ([sortKeyOf]), "&" read as "and", every other character that is not a
/// letter or digit a word break ("Hip-Hop" → "hip hop", "R&B" → "r and b").
String moodWordsOf(String genre) =>
    sortKeyOf(genre)
        .replaceAll('&', ' and ')
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((word) => word.isNotEmpty)
        .join(' ');

/// Whether [genre] belongs to [mood]: one of the mood's genre words appears
/// in it as whole words ("Indie Rock" fits Commute through "indie" and
/// Energy through "rock"; "Rockabilly" fits neither). A genre can fit
/// several moods, or none.
bool genreFitsMood(String genre, HomeMood mood) {
  final words = ' ${moodWordsOf(genre)} ';
  if (words.trim().isEmpty) return false;
  return mood.genreWords.any((word) => words.contains(' $word '));
}

/// The moods [genre] fits, in chip order.
List<HomeMood> moodsOfGenre(String genre) => [
  for (final mood in HomeMood.values)
    if (genreFitsMood(genre, mood)) mood,
];

/// Of [genres] (the library's), those that fit [mood], in the order given.
List<String> genresForMood(HomeMood mood, Iterable<String> genres) => [
  for (final genre in genres)
    if (genreFitsMood(genre, mood)) genre,
];
