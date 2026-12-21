/// How hard a Passphrase is to guess, as the StrengthMeter shows it. The index
/// is how many of its segments are filled.
enum PassphraseStrength {
  /// Under 8 characters, or the same few repeated: refused.
  tooShort,
  weak,
  fair,
  strong,
  veryStrong;

  /// Length counts most, and several words more than odd characters.
  // shortcut: no dictionary, so "password password" rates well; add one if
  // Backups are ever uploaded for the user.
  static PassphraseStrength of(String passphrase) {
    final length = passphrase.trim().runes.length;
    if (length < 8 || passphrase.runes.toSet().length < 4) return tooShort;
    final words = passphrase.trim().split(RegExp(r'\s+')).toSet().length;
    if (length >= 20 && words >= 4) return veryStrong;
    if (length >= 16 || (length >= 12 && words >= 3)) return strong;
    if (length >= 12) return fair;
    return weak;
  }

  bool get accepted => this != tooShort;
}
