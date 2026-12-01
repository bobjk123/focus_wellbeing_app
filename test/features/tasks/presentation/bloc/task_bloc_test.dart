import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import 'package:focus_wellbeing_app/features/tasks/domain/repositories/task_repository.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_bloc.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_event.dart';
import 'package:focus_wellbeing_app/features/tasks/presentation/bloc/task_state.dart';
import 'package:mocktail/mocktail.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  late TaskBloc bloc;
  late MockTaskRepository mockRepository;

  final sampleTask = UserTask()
    ..uuid = 't-1'
    ..title = 'Implementar CRUD'
    ..priority = TaskPriority.high
    ..estimatedPomodoros = 2
    ..completedPomodoros = 0
    ..isCompleted = false
    ..createdAt = DateTime(2026, 12, 1)
    ..updatedAt = DateTime(2026, 12, 1);

  setUpAll(() {
    registerFallbackValue(sampleTask);
  });

  setUp(() {
    mockRepository = MockTaskRepository();
    bloc = TaskBloc(repository: mockRepository);
  });

  tearDown(() => bloc.close());

  group('TaskBloc', () {
    blocTest<TaskBloc, TaskState>(
      'emite [Loading, Loaded] al cargar tareas',
      build: () {
        when(() => mockRepository.getTasks())
            .thenAnswer((_) async => [sampleTask]);
        return bloc;
      },
      act: (b) => b.add(LoadTasksEvent()),
      expect: () => [
        isA<TaskLoadingState>(),
        predicate<TaskState>(
            (s) => s is TasksLoadedState && s.tasks.length == 1),
      ],
    );

    blocTest<TaskBloc, TaskState>(
      'crea tarea y emite TasksLoadedState actualizado',
      build: () {
        when(() => mockRepository.saveTask(any())).thenAnswer((_) async {});
        when(() => mockRepository.getTasks())
            .thenAnswer((_) async => [sampleTask]);
        return bloc;
      },
      act: (b) => b.add(CreateTaskEvent(
        title: 'Implementar CRUD',
        priority: TaskPriority.high,
        estimatedPomodoros: 2,
      )),
      expect: () => [
        predicate<TaskState>(
            (s) => s is TasksLoadedState && s.tasks.first.title == 'Implementar CRUD'),
      ],
      verify: (_) {
        verify(() => mockRepository.saveTask(any())).called(1);
      },
    );

    blocTest<TaskBloc, TaskState>(
      'alterna estado completado y elimina tarea',
      build: () {
        when(() => mockRepository.toggleTaskCompletion('t-1', true))
            .thenAnswer((_) async {});
        when(() => mockRepository.deleteTask('t-1')).thenAnswer((_) async {});
        when(() => mockRepository.getTasks()).thenAnswer((_) async => []);
        return bloc;
      },
      act: (b) {
        b.add(ToggleTaskCompletionEvent(uuid: 't-1', isCompleted: true));
        b.add(DeleteTaskEvent('t-1'));
      },
      expect: () => [
        predicate<TaskState>((s) => s is TasksLoadedState && s.tasks.isEmpty),
        predicate<TaskState>((s) => s is TasksLoadedState && s.tasks.isEmpty),
      ],
    );
  });
}
