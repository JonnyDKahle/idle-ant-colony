/// User settings (spec §15, §16). All default ON but low/subtle.
class Settings {
  static const int schemaVersion = 1;

  final bool soundEffects;
  final bool ambience;
  final bool haptics;

  const Settings({
    this.soundEffects = true,
    this.ambience = true,
    this.haptics = true,
  });

  Settings copyWith({bool? soundEffects, bool? ambience, bool? haptics}) =>
      Settings(
        soundEffects: soundEffects ?? this.soundEffects,
        ambience: ambience ?? this.ambience,
        haptics: haptics ?? this.haptics,
      );

  Map<String, dynamic> toJson() => {
        'v': schemaVersion,
        'soundEffects': soundEffects,
        'ambience': ambience,
        'haptics': haptics,
      };

  factory Settings.fromJson(Map<String, dynamic> j) {
    bool b(String k, bool def) => j[k] is bool ? j[k] as bool : def;
    return Settings(
      soundEffects: b('soundEffects', true),
      ambience: b('ambience', true),
      haptics: b('haptics', true),
    );
  }
}
