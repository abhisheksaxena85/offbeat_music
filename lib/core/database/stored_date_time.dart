/// [value] in the form every repository writes a timestamp: UTC, cut to whole
/// milliseconds.
///
/// Dates are stored as ISO-8601 text (`build.yaml`). Text only sorts in time
/// order when every value has the same offset, and `toIso8601String` writes
/// six fraction digits instead of three when microseconds are set, so both
/// are normalised here. Reads therefore return the same instant in UTC.
DateTime storedDateTime(DateTime value) {
  final utc = value.toUtc();
  return utc.subtract(Duration(microseconds: utc.microsecond));
}
