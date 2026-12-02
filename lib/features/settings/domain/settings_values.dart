/// Which of the two apps the person uses (FEAT-003, `mode-question.md`).
///
/// Chosen once on "Simple or Studio?" (S-06) and changed with the Mode
/// switch in Settings (S-60). Stored by `name`, so the names must not change.
enum AppMode { simple, studio }

/// Where the accent colour comes from (S-61 "Accent colour").
///
/// Stored by `name`, so the names must not change.
enum AccentSource {
  /// "From the artwork": the colour follows whatever is playing
  /// (`design-direction.md` §2.2). The default.
  artwork,

  /// "One fixed colour": the swatch chosen in `FixedAccent` (Brass unless
  /// the person picks another).
  fixed,
}

/// How round sleeves and artwork are (S-61 "Sleeve corners").
///
/// Stored by `name`, so the names must not change.
enum SleeveCorners {
  /// No rounding.
  square,

  /// The default: the radii of `design-direction.md` §4
  /// (`OffbeatRadii.sleeveFor`).
  soft,

  /// Twice the §4 radii.
  round;

  /// How many times the §4 sleeve radii the sleeves take
  /// (`OffbeatSleeveShape.scale`, WI-039): 0, 1, 2. Not drawn anywhere; the
  /// three settings only name the choice.
  double get scale => switch (this) {
    SleeveCorners.square => 0,
    SleeveCorners.soft => 1,
    SleeveCorners.round => 2,
  };
}
