// WI-031: Studio Home's mood chips and the genre groups behind them (the
// table in WI-031's work item).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_moods.dart';

void main() {
  test('the chips in the order B-S10-Home draws them', () {
    expect(HomeMood.values, [
      HomeMood.focus,
      HomeMood.energy,
      HomeMood.unwind,
      HomeMood.commute,
    ]);
  });

  test('genre tags are read as words: case, accents, "&" and marks', () {
    expect(moodWordsOf('Hip-Hop'), 'hip hop');
    expect(moodWordsOf('R&B'), 'r and b');
    expect(moodWordsOf('  Drum & Bass '), 'drum and bass');
    expect(moodWordsOf('Lo-Fi / Chill'), 'lo fi chill');
    expect(moodWordsOf('Électronique'), 'electronique');
    expect(moodWordsOf('Singer/Songwriter'), 'singer songwriter');
    expect(moodWordsOf('---'), '');
  });

  test('each mood matches its genre words', () {
    final cases = <String, List<HomeMood>>{
      'Ambient': [HomeMood.focus],
      'Classical': [HomeMood.focus],
      'Lo-Fi': [HomeMood.focus],
      'Post-Rock': [HomeMood.focus, HomeMood.energy],
      'Soundtrack': [HomeMood.focus],
      'Rock': [HomeMood.energy],
      'Heavy Metal': [HomeMood.energy],
      'Drum & Bass': [HomeMood.energy],
      'House': [HomeMood.energy],
      'Hip-Hop': [HomeMood.energy, HomeMood.commute],
      'Jazz': [HomeMood.unwind],
      'Folk': [HomeMood.unwind],
      'Singer-Songwriter': [HomeMood.unwind],
      'R&B': [HomeMood.unwind, HomeMood.commute],
      'Bossa Nova': [HomeMood.unwind],
      'Indie': [HomeMood.commute],
      'Indie Rock': [HomeMood.energy, HomeMood.commute],
      'Synthpop': [HomeMood.commute],
      'K-Pop': [HomeMood.commute],
      'Country': [HomeMood.commute],
    };
    for (final MapEntry(key: genre, value: moods) in cases.entries) {
      expect(moodsOfGenre(genre), moods, reason: genre);
    }
  });

  test('only whole words match', () {
    expect(moodsOfGenre('Rockabilly'), isEmpty);
    expect(moodsOfGenre('Popular'), isEmpty);
    expect(moodsOfGenre('Scorecards'), isEmpty);
    expect(moodsOfGenre('Trapeze'), isEmpty);
  });

  test('a genre no mood knows fits none; an empty tag fits none', () {
    expect(moodsOfGenre('Polka'), isEmpty);
    expect(moodsOfGenre(''), isEmpty);
    expect(moodsOfGenre('&'), isEmpty);
  });

  test('genre words are written as the matcher reads them', () {
    for (final mood in HomeMood.values) {
      for (final word in mood.genreWords) {
        expect(moodWordsOf(word), word, reason: '$mood: "$word"');
      }
      expect(mood.genreWords.toSet(), hasLength(mood.genreWords.length));
    }
  });

  test("the library's genres for a mood, in the order given", () {
    const library = ['Jazz', 'Indie Rock', 'Polka', 'Ambient', 'Soul'];

    expect(genresForMood(HomeMood.unwind, library), ['Jazz', 'Soul']);
    expect(genresForMood(HomeMood.energy, library), ['Indie Rock']);
    expect(genresForMood(HomeMood.focus, library), ['Ambient']);
    expect(genresForMood(HomeMood.commute, library), ['Indie Rock']);
    expect(genresForMood(HomeMood.focus, const []), isEmpty);
  });
}
