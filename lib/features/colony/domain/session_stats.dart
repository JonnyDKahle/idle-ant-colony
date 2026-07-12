import 'dart:convert';

/// Counters for the CURRENT focus session (reset when a session starts).
/// Feeds the session summary (spec §3.3).
class SessionStats {
  final int eggsLaid;
  final int antsHatched;
  final int excavationSteps;
  final int attacksSurvived;
  final int workersLost;
  final int largestWaveSurvived;

  const SessionStats({
    this.eggsLaid = 0,
    this.antsHatched = 0,
    this.excavationSteps = 0,
    this.attacksSurvived = 0,
    this.workersLost = 0,
    this.largestWaveSurvived = 0,
  });

  SessionStats copyWith({
    int? eggsLaid,
    int? antsHatched,
    int? excavationSteps,
    int? attacksSurvived,
    int? workersLost,
    int? largestWaveSurvived,
  }) {
    return SessionStats(
      eggsLaid: eggsLaid ?? this.eggsLaid,
      antsHatched: antsHatched ?? this.antsHatched,
      excavationSteps: excavationSteps ?? this.excavationSteps,
      attacksSurvived: attacksSurvived ?? this.attacksSurvived,
      workersLost: workersLost ?? this.workersLost,
      largestWaveSurvived: largestWaveSurvived ?? this.largestWaveSurvived,
    );
  }

  Map<String, dynamic> toJson() => {
        'eggsLaid': eggsLaid,
        'antsHatched': antsHatched,
        'excavationSteps': excavationSteps,
        'attacksSurvived': attacksSurvived,
        'workersLost': workersLost,
        'largestWaveSurvived': largestWaveSurvived,
      };

  factory SessionStats.fromJson(Map<String, dynamic> j) => SessionStats(
        eggsLaid: (j['eggsLaid'] ?? 0) as int,
        antsHatched: (j['antsHatched'] ?? 0) as int,
        excavationSteps: (j['excavationSteps'] ?? 0) as int,
        attacksSurvived: (j['attacksSurvived'] ?? 0) as int,
        workersLost: (j['workersLost'] ?? 0) as int,
        largestWaveSurvived: (j['largestWaveSurvived'] ?? 0) as int,
      );

  String encode() => jsonEncode(toJson());

  @override
  String toString() => 'SessionStats(${encode()})';
}
