import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';

abstract class TaskRepository {
  Future<List<UserTask>> getTasks();
  Future<void> saveTask(UserTask task);
  Future<void> toggleTaskCompletion(String uuid, bool isCompleted);
  Future<void> deleteTask(String uuid);
}
