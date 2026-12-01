import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_local_datasource.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskLocalDataSource localDataSource;

  TaskRepositoryImpl({required this.localDataSource});

  @override
  Future<List<UserTask>> getTasks() => localDataSource.getTasks();

  @override
  Future<void> saveTask(UserTask task) => localDataSource.saveTask(task);

  @override
  Future<void> toggleTaskCompletion(String uuid, bool isCompleted) =>
      localDataSource.toggleTaskCompletion(uuid, isCompleted);

  @override
  Future<void> deleteTask(String uuid) => localDataSource.deleteTask(uuid);
}
