import 'package:flutter_test/flutter_test.dart';
import 'package:focus_wellbeing_app/core/ai/entities/ai_recommendation.dart';
import 'package:focus_wellbeing_app/core/ai/slm_engine.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';

void main() {
  late SlmEngine engine;

  setUp(() {
    engine = SlmEngine();
  });

  PomodoroSession buildSession({
    required int durationMinutes,
    required int fatigueRating,
    DateTime? startTime,
  }) {
    final now = startTime ?? DateTime.now();
    return PomodoroSession()
      ..uuid = 's-${now.microsecondsSinceEpoch}'
      ..taskId = 't1'
      ..durationMinutes = durationMinutes
      ..startTime = now
      ..endTime = now.add(Duration(minutes: durationMinutes))
      ..isSuccessful = true
      ..fatigueRating = fatigueRating
      ..calendarSyncStatus = SyncStatus.pending;
  }

  group('SlmEngine', () {
    test('no emite recomendaciones cuando fatiga y tiempo son saludables',
        () async {
      final recs = await engine.evaluateCognitiveLoad(
        recentSessions: [
          buildSession(durationMinutes: 25, fatigueRating: 2),
        ],
        usageLimits: const [],
        upcomingEvents: const [],
      );

      expect(recs, isEmpty);
    });

    test('emite restBreak cuando el promedio de fatiga es >= 3.8', () async {
      final recs = await engine.evaluateCognitiveLoad(
        recentSessions: [
          buildSession(durationMinutes: 25, fatigueRating: 4),
          buildSession(durationMinutes: 25, fatigueRating: 4),
        ],
        usageLimits: const [],
        upcomingEvents: const [],
      );

      expect(recs.any((r) => r.type == RecommendationType.restBreak), isTrue);
    });

    test('emite screenDisconnect al acumular >= 180 min de enfoque hoy',
        () async {
      final now = DateTime.now();
      final recs = await engine.evaluateCognitiveLoad(
        recentSessions: [
          buildSession(
              durationMinutes: 100, fatigueRating: 2, startTime: now),
          buildSession(
              durationMinutes: 90, fatigueRating: 2, startTime: now),
        ],
        usageLimits: const [],
        upcomingEvents: const [],
      );

      expect(
        recs.any((r) => r.type == RecommendationType.screenDisconnect),
        isTrue,
      );
    });

    test('emite rescheduleTask cuando hay un evento dentro de 30 minutos',
        () async {
      final now = DateTime.now();
      final event = CalendarEvent()
        ..googleEventId = 'ev-1'
        ..title = 'Reunión'
        ..startTime = now.add(const Duration(minutes: 15))
        ..endTime = now.add(const Duration(minutes: 45));

      final recs = await engine.evaluateCognitiveLoad(
        recentSessions: const [],
        usageLimits: const [],
        upcomingEvents: [event],
      );

      expect(
        recs.any((r) => r.type == RecommendationType.rescheduleTask),
        isTrue,
      );
    });
  });
}
