import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_bloc.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_event.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_state.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_bloc.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_event.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_state.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/pages/tasks_page.dart';
import 'package:mocktail/mocktail.dart';

class MockTaskBloc extends MockBloc<TaskEvent, TaskState> implements TaskBloc {}

class MockPomodoroBloc extends MockBloc<PomodoroEvent, PomodoroState>
    implements PomodoroBloc {}

void main() {
  late MockTaskBloc mockTaskBloc;
  late MockPomodoroBloc mockPomodoroBloc;

  setUp(() {
    mockTaskBloc = MockTaskBloc();
    mockPomodoroBloc = MockPomodoroBloc();
    when(() => mockPomodoroBloc.state).thenReturn(PomodoroInitialState());
  });

  Widget buildSubject() {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<TaskBloc>.value(value: mockTaskBloc),
          BlocProvider<PomodoroBloc>.value(value: mockPomodoroBloc),
        ],
        child: const TasksPage(),
      ),
    );
  }

  testWidgets('muestra estado vacío cuando no hay tareas', (tester) async {
    when(() => mockTaskBloc.state).thenReturn(TasksLoadedState(const []));

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Sin tareas pendientes'), findsOneWidget);
    expect(find.text('Crear tarea'), findsOneWidget);
  });

  testWidgets('renderiza lista de tareas con progreso y botón Enfocar',
      (tester) async {
    final task = UserTask()
      ..uuid = 't-1'
      ..title = 'Diseñar pruebas'
      ..description = 'Revisar BLoC de tareas'
      ..priority = TaskPriority.urgent
      ..estimatedPomodoros = 4
      ..completedPomodoros = 1
      ..isCompleted = false
      ..createdAt = DateTime(2026, 12, 1)
      ..updatedAt = DateTime(2026, 12, 1);

    when(() => mockTaskBloc.state).thenReturn(TasksLoadedState([task]));

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Diseñar pruebas'), findsOneWidget);
    expect(find.text('Urgente'), findsOneWidget);
    expect(find.text('1/4 pomodoros'), findsOneWidget);
    expect(find.text('Enfocar'), findsOneWidget);
  });
}
