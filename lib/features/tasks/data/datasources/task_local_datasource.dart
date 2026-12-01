import 'package:focus_wellbeing_app/core/database/sqlite_database.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';

abstract class TaskLocalDataSource {
  Future<List<UserTask>> getTasks();
  Future<void> saveTask(UserTask task);
  Future<void> toggleTaskCompletion(String uuid, bool isCompleted);
  Future<void> deleteTask(String uuid);
}

class TaskLocalDataSourceImpl implements TaskLocalDataSource {
  final SqliteDatabase database;

  TaskLocalDataSourceImpl(this.database);

  @override
  Future<List<UserTask>> getTasks() => database.getUserTasks();

  @override
  Future<void> saveTask(UserTask task) => database.saveUserTask(task);

  @override
  Future<void> toggleTaskCompletion(String uuid, bool isCompleted) =>
      database.toggleTaskCompletion(uuid, isCompleted);

  @override
  Future<void> deleteTask(String uuid) => database.deleteUserTask(uuid);
}
