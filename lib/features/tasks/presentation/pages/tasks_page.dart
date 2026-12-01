import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/bloc/pomodoro_bloc.dart';
import 'package:focus_wellbeing_app/features/focus_pomodoro/presentation/pages/pomodoro_timer_page.dart';
import 'package:focus_wellbeing_app/features/shared/data/models/app_entities.dart';
import 'package:focus_wellbeing_app/features/shared/presentation/widgets/skeleton_box.dart';

import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../bloc/task_state.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  @override
  void initState() {
    super.initState();
    context.read<TaskBloc>().add(LoadTasksEvent());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Tareas'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tasks_create_fab',
        onPressed: () => _showCreateTaskDialog(context),
        icon: const Icon(Icons.add_task),
        label: const Text('Nueva tarea'),
      ),
      body: BlocConsumer<TaskBloc, TaskState>(
        listener: (context, state) {
          if (state is TaskErrorState) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: theme.colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is TaskLoadingState) {
            return _buildLoadingSkeleton();
          }

          if (state is TasksLoadedState) {
            if (state.tasks.isEmpty) {
              return _buildEmptyState(context, theme);
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<TaskBloc>().add(LoadTasksEvent());
              },
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 720;
                      if (isWide) {
                        final itemWidth = (constraints.maxWidth - 48) / 2;
                        return SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: state.tasks
                                .map((task) => SizedBox(
                                      width: itemWidth,
                                      child: _buildTaskCard(context, task),
                                    ))
                                .toList(),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        itemCount: state.tasks.length,
                        itemBuilder: (context, index) =>
                            _buildTaskCard(context, state.tasks[index]),
                      );
                    },
                  ),
                ),
              ),
            );
          }

          return _buildEmptyState(context, theme);
        },
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            DashboardCardSkeleton(),
            SizedBox(height: 12),
            DashboardCardSkeleton(),
            SizedBox(height: 12),
            DashboardCardSkeleton(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.checklist_outlined,
                size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Sin tareas pendientes',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Crea tu primera tarea para organizar tus bloques de enfoque Pomodoro.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _showCreateTaskDialog(context),
              icon: const Icon(Icons.add_task),
              label: const Text('Crear tarea'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(BuildContext context, UserTask task) {
    final theme = Theme.of(context);
    final priorityInfo = _priorityMeta(task.priority, theme);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Semantics(
                  label: 'Marcar ${task.title} como completada',
                  child: Checkbox(
                    value: task.isCompleted,
                    onChanged: (value) {
                      if (value == null) return;
                      context.read<TaskBloc>().add(
                            ToggleTaskCompletionEvent(
                              uuid: task.uuid,
                              isCompleted: value,
                            ),
                          );
                    },
                  ),
                ),
                Expanded(
                  child: Text(
                    task.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    priorityInfo.label,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: priorityInfo.fg),
                  ),
                  backgroundColor: priorityInfo.bg,
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            if (task.description != null && task.description!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: Text(
                  task.description!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${task.completedPomodoros}/${task.estimatedPomodoros} pomodoros',
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!task.isCompleted)
                    Semantics(
                      label: 'Iniciar enfoque para ${task.title}',
                      excludeSemantics: true,
                      child: TextButton.icon(
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('Enfocar'),
                        onPressed: () async {
                          final pomodoroBloc = context.read<PomodoroBloc>();
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BlocProvider<PomodoroBloc>.value(
                                value: pomodoroBloc,
                                child: PomodoroTimerPage(
                                  taskId: task.uuid,
                                  taskTitle: task.title,
                                ),
                              ),
                            ),
                          );
                          if (context.mounted) {
                            context.read<TaskBloc>().add(LoadTasksEvent());
                          }
                        },
                      ),
                    ),
                  IconButton(
                    tooltip: 'Eliminar tarea ${task.title}',
                    icon: Icon(Icons.delete_outline,
                        color: theme.colorScheme.error),
                    onPressed: () => context
                        .read<TaskBloc>()
                        .add(DeleteTaskEvent(task.uuid)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({String label, Color bg, Color fg}) _priorityMeta(
    TaskPriority priority,
    ThemeData theme,
  ) {
    switch (priority) {
      case TaskPriority.urgent:
        return (
          label: 'Urgente',
          bg: theme.colorScheme.errorContainer,
          fg: theme.colorScheme.onErrorContainer,
        );
      case TaskPriority.high:
        return (
          label: 'Alta',
          bg: theme.colorScheme.tertiaryContainer,
          fg: theme.colorScheme.onTertiaryContainer,
        );
      case TaskPriority.medium:
        return (
          label: 'Media',
          bg: theme.colorScheme.secondaryContainer,
          fg: theme.colorScheme.onSecondaryContainer,
        );
      case TaskPriority.low:
        return (
          label: 'Baja',
          bg: theme.colorScheme.surfaceContainerHighest,
          fg: theme.colorScheme.onSurfaceVariant,
        );
    }
  }

  void _showCreateTaskDialog(BuildContext context) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    TaskPriority selectedPriority = TaskPriority.medium;
    int estimatedPomodoros = 2;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nueva tarea'),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Título',
                      hintText: 'Ej. Revisar arquitectura BLoC',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Descripción (opcional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: selectedPriority,
                    decoration: const InputDecoration(labelText: 'Prioridad'),
                    items: const [
                      DropdownMenuItem(
                          value: TaskPriority.low, child: Text('Baja')),
                      DropdownMenuItem(
                          value: TaskPriority.medium, child: Text('Media')),
                      DropdownMenuItem(
                          value: TaskPriority.high, child: Text('Alta')),
                      DropdownMenuItem(
                          value: TaskPriority.urgent, child: Text('Urgente')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedPriority = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('Pomodoros estimados: $estimatedPomodoros'),
                  Semantics(
                    label: 'Pomodoros estimados',
                    child: Slider(
                      value: estimatedPomodoros.toDouble(),
                      min: 1,
                      max: 8,
                      divisions: 7,
                      label: '$estimatedPomodoros',
                      onChanged: (value) {
                        setDialogState(
                            () => estimatedPomodoros = value.round());
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isEmpty) return;
              context.read<TaskBloc>().add(
                    CreateTaskEvent(
                      title: title,
                      description: descriptionController.text,
                      priority: selectedPriority,
                      estimatedPomodoros: estimatedPomodoros,
                    ),
                  );
              Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
