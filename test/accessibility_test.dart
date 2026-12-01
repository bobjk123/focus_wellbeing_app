import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_bloc.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_event.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_state.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/pages/forest_view_page.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/pages/pomodoro_timer_page.dart';
import 'package:focus_wellbeing_app/features/reports/presentation/pages/weekly_reports_page.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_bloc.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_event.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_state.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/pages/tasks_page.dart';
import 'package:mocktail/mocktail.dart';

class MockPomodoroBloc extends MockBloc<PomodoroEvent, PomodoroState>
    implements PomodoroBloc {}

class MockTaskBloc extends MockBloc<TaskEvent, TaskState> implements TaskBloc {}

Future<void> _expectAccessible(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  handle.dispose();
}

void main() {
  testWidgets('PomodoroTimerPage cumple guías de accesibilidad WCAG',
      (tester) async {
    final pomodoroBloc = MockPomodoroBloc();
    when(() => pomodoroBloc.state).thenReturn(PomodoroInitialState());

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<PomodoroBloc>.value(
          value: pomodoroBloc,
          child: const PomodoroTimerPage(
            taskId: 't1',
            taskTitle: 'Estudio',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _expectAccessible(tester);
  });

  testWidgets('ForestViewPage cumple guías de accesibilidad WCAG',
      (tester) async {
    final now = DateTime.now();
    final trees = [
      PlantTree()
        ..uuid = 't1'
        ..species = 'Roble Nobilis'
        ..status = TreeStatus.completed
        ..plantedAt = now
        ..growthDurationMinutes = 25,
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: ForestViewPage(initialTrees: trees),
      ),
    );
    await tester.pumpAndSettle();

    await _expectAccessible(tester);
  });

  testWidgets('WeeklyReportsPage cumple guías de accesibilidad WCAG',
      (tester) async {
    final limit = UsageLimit()
      ..packageName = 'com.example.app'
      ..appName = 'App'
      ..dailyLimitMinutes = 60
      ..currentUsageMinutes = 20
      ..isBlocked = false
      ..lastUpdated = DateTime.now();

    await tester.pumpWidget(
      MaterialApp(
        home: WeeklyReportsPage(
          initialWeeklyFocusMinutes: const [25, 30, 0, 25, 0, 0, 0],
          initialUsageLimits: [limit],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _expectAccessible(tester);
  });

  testWidgets('TasksPage cumple guías de accesibilidad WCAG', (tester) async {
    final taskBloc = MockTaskBloc();
    final pomodoroBloc = MockPomodoroBloc();
    when(() => pomodoroBloc.state).thenReturn(PomodoroInitialState());

    final task = UserTask()
      ..uuid = 't-1'
      ..title = 'Revisar accesibilidad'
      ..priority = TaskPriority.high
      ..estimatedPomodoros = 2
      ..completedPomodoros = 0
      ..isCompleted = false
      ..createdAt = DateTime(2026, 12, 1)
      ..updatedAt = DateTime(2026, 12, 1);
    when(() => taskBloc.state).thenReturn(TasksLoadedState([task]));

    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<PomodoroBloc>.value(value: pomodoroBloc),
          ],
          child: const TasksPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _expectAccessible(tester);
  });
}
