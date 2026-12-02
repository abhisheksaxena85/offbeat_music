/// The version Settings shows ("Version", "About Offbeat", the licence
/// page; WI-039): the `version` in `pubspec.yaml` without its build number.
/// Kept here instead of read at run time (no package for it, ADR-008's
/// offline rule needs none); a test fails when the two differ.
const String offbeatVersion = '1.0.0';
