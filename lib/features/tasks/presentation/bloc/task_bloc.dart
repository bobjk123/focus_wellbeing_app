import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_event.dart';
import 'task_state.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository repository;

  TaskBloc({required this.repository}) : super(TaskLoadingState()) {
    on<LoadTasksEvent>(_onLoadTasks);
    on<CreateTaskEvent>(_onCreateTask);
    on<ToggleTaskCompletionEvent>(_onToggleTask);
    on<DeleteTaskEvent>(_onDeleteTask);
  }

  Future<void> _onLoadTasks(
    LoadTasksEvent event,
    Emitter<TaskState> emit,
  ) async {
    emit(TaskLoadingState());
    try {
      final tasks = await repository.getTasks();
      emit(TasksLoadedState(tasks));
    } catch (e) {
      emit(TaskErrorState('No se pudieron cargar las tareas: $e'));
    }
  }

  Future<void> _onCreateTask(
    CreateTaskEvent event,
    Emitter<TaskState> emit,
  ) async {
    try {
      final now = DateTime.now();
      final task = UserTask()
        ..uuid = 'task_${now.microsecondsSinceEpoch}'
        ..title = event.title.trim()
        ..description = event.description?.trim().isEmpty == true
            ? null
            : event.description?.trim()
        ..priority = event.priority
        ..estimatedPomodoros = event.estimatedPomodoros
        ..completedPomodoros = 0
        ..dueDate = event.dueDate
        ..isCompleted = false
        ..createdAt = now
        ..updatedAt = now;

      await repository.saveTask(task);
      final tasks = await repository.getTasks();
      emit(TasksLoadedState(tasks));
    } catch (e) {
      emit(TaskErrorState('No se pudo guardar la tarea: $e'));
    }
  }

  Future<void> _onToggleTask(
    ToggleTaskCompletionEvent event,
    Emitter<TaskState> emit,
  ) async {
    try {
      await repository.toggleTaskCompletion(event.uuid, event.isCompleted);
      final tasks = await repository.getTasks();
      emit(TasksLoadedState(tasks));
    } catch (e) {
      emit(TaskErrorState('No se pudo actualizar la tarea: $e'));
    }
  }

  Future<void> _onDeleteTask(
    DeleteTaskEvent event,
    Emitter<TaskState> emit,
  ) async {
    try {
      await repository.deleteTask(event.uuid);
      final tasks = await repository.getTasks();
      emit(TasksLoadedState(tasks));
    } catch (e) {
      emit(TaskErrorState('No se pudo eliminar la tarea: $e'));
    }
  }
}
