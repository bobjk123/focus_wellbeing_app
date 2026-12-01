import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';

abstract class TaskState {}

class TaskLoadingState extends TaskState {}

class TasksLoadedState extends TaskState {
  final List<UserTask> tasks;

  TasksLoadedState(this.tasks);
}

class TaskErrorState extends TaskState {
  final String message;

  TaskErrorState(this.message);
}
