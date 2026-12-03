import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import '../../value_equality.dart';

void main() {
  group('MediaId', () {
    test('a MediaStore id is written with the source prefix', () {
      final id = MediaId.mediaStore(1234);
      expect(id.source, MediaSource.mediaStore);
      expect(id.sourceId, '1234');
      expect(id.value, 'ms:1234');
      expect('$id', 'ms:1234');
    });

    test('parse reads back what value writes', () {
      for (final raw in [0, 7, 1234, 9007199254740991]) {
        final id = MediaId.mediaStore(raw);
        expect(MediaId.parse(id.value), id);
      }
    });

    test('value equality', () {
      expectValueEquality(MediaId.mediaStore(42), MediaId.parse('ms:42'), {
        'sourceId': MediaId.mediaStore(43),
      });
    });

    test('the same source id is the same id, so rescans keep ids', () {
      final ids = {MediaId.mediaStore(5), MediaId.mediaStore(5)};
      expect(ids, hasLength(1));
    });

    test('rejects malformed ids', () {
      for (final text in [
        '',
        '42',
        ':42',
        'ms:',
        'ms:-1',
        'ms:007',
        'ms:4.2',
        'ms:abc',
        'ms: 42',
        'xx:42',
        'MS:42',
      ]) {
        expect(
          () => MediaId.parse(text),
          throwsFormatException,
          reason: '"$text"',
        );
        expect(MediaId.tryParse(text), isNull, reason: '"$text"');
      }
    });

    test('constructors validate the source id', () {
      expect(() => MediaId.mediaStore(-1), throwsArgumentError);
      expect(() => MediaId(MediaSource.mediaStore, '01'), throwsArgumentError);
      expect(MediaId(MediaSource.mediaStore, '0'), MediaId.mediaStore(0));
    });

    test('app-made groups: tag (ADR-010) and wav (ADR-015)', () {
      expect(MediaId.parse('tag:7').source, MediaSource.tag);
      final wav = MediaId.parse('wav:7');
      expect(
        (wav.source, wav.sourceId, wav.value),
        (MediaSource.wav, '7', 'wav:7'),
      );
      expect(wav, isNot(MediaId.parse('tag:7')));
      expect(wav, isNot(MediaId.mediaStore(7)));
      for (final text in ['wav:', 'wav:-1', 'wav:07', 'wav:x', 'WAV:7']) {
        expect(MediaId.tryParse(text), isNull, reason: '"$text"');
      }
    });

    test('every source has a unique, separator-free prefix', () {
      final prefixes = MediaSource.values.map((s) => s.prefix).toList();
      expect(prefixes.toSet(), hasLength(prefixes.length));
      for (final prefix in prefixes) {
        expect(prefix, isNotEmpty);
        expect(prefix.contains(MediaId.separator), isFalse);
        expect(MediaSource.fromPrefix(prefix)?.prefix, prefix);
      }
      expect(MediaSource.fromPrefix('nope'), isNull);
    });
  });
}
