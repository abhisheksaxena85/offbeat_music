import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/stored_date_time.dart';

void main() {
  test('a UTC time with whole milliseconds is kept as it is', () {
    final value = DateTime.utc(2026, 11, 30, 21, 4, 9, 487);

    expect(storedDateTime(value), value);
    expect(storedDateTime(value).isUtc, isTrue);
  });

  test('microseconds are cut, not rounded', () {
    expect(
      storedDateTime(DateTime.utc(2026, 11, 30, 21, 4, 9, 487, 999)),
      DateTime.utc(2026, 11, 30, 21, 4, 9, 487),
    );
  });

  test('a local time becomes the same instant in UTC', () {
    final local = DateTime(2026, 11, 30, 9, 41, 3, 125, 400);

    final stored = storedDateTime(local);

    expect(stored.isUtc, isTrue);
    expect(
      stored.isAtSameMomentAs(
        local.subtract(const Duration(microseconds: 400)),
      ),
      isTrue,
    );
    // Three fraction digits, so text dates sort in time order.
    expect(stored.toIso8601String(), endsWith('.125Z'));
  });
}
