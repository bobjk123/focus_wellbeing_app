import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';

abstract class TaskEvent {}

class LoadTasksEvent extends TaskEvent {}

class CreateTaskEvent extends TaskEvent {
  final String title;
  final String? description;
  final TaskPriority priority;
  final int estimatedPomodoros;
  final DateTime? dueDate;

  CreateTaskEvent({
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.estimatedPomodoros = 1,
    this.dueDate,
  });
}

class ToggleTaskCompletionEvent extends TaskEvent {
  final String uuid;
  final bool isCompleted;

  ToggleTaskCompletionEvent({
    required this.uuid,
    required this.isCompleted,
  });
}

class DeleteTaskEvent extends TaskEvent {
  final String uuid;

  DeleteTaskEvent(this.uuid);
}
