import 'package:flutter_test/flutter_test.dart';

/// Checks value equality: [value] equals [same] (a separately built instance
/// with the same fields) with the same hash code, and differs from every
/// entry of [changed], each built with exactly one field changed (the key
/// names the field, for the failure message).
void expectValueEquality<T extends Object>(
  T value,
  T same,
  Map<String, T> changed,
) {
  expect(identical(value, same), isFalse, reason: 'build two instances');
  expect(value, same);
  expect(value.hashCode, same.hashCode);
  for (final MapEntry(key: field, value: other) in changed.entries) {
    expect(value == other, isFalse, reason: 'a different $field must differ');
    expect(other == value, isFalse, reason: 'symmetry for $field');
  }
}
