import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:focus_wellbeing_app/core/ai/entities/ai_recommendation.dart';
import 'package:focus_wellbeing_app/core/ai/slm_engine.dart';
import 'package:focus_wellbeing_app/core/database/sqlite_database.dart';
import 'package:focus_wellbeing_app/injection_container.dart' as di;

import '../../../calendar_sync/presentation/bloc/calendar_sync_bloc.dart';
import '../../../calendar_sync/presentation/bloc/calendar_sync_event.dart';
import '../../../calendar_sync/presentation/bloc/calendar_sync_state.dart';
import '../../../digital_wellbeing/presentation/bloc/digital_wellbeing_bloc.dart';
import '../../../digital_wellbeing/presentation/bloc/digital_wellbeing_state.dart';
import '../../../digital_wellbeing/presentation/pages/digital_wellbeing_page.dart';
import '../../../focus_pomodoro/presentation/bloc/pomodoro_bloc.dart';
import '../../../focus_pomodoro/presentation/bloc/pomodoro_event.dart';
import '../../../focus_pomodoro/presentation/bloc/pomodoro_state.dart';
import '../../../focus_pomodoro/presentation/pages/forest_view_page.dart';
import '../../../focus_pomodoro/presentation/pages/pomodoro_timer_page.dart';
import '../../../focus_pomodoro/presentation/widgets/ai_recommendation_card.dart';
import '../../../reports/presentation/pages/weekly_reports_page.dart';
import '../../../tasks/presentation/bloc/task_bloc.dart';
import '../../../tasks/presentation/bloc/task_event.dart';
import '../../../tasks/presentation/bloc/task_state.dart';
import '../../../tasks/presentation/pages/tasks_page.dart';
import '../../data/models/app_entities.dart';
import '../widgets/skeleton_box.dart';

class DashboardPage extends StatefulWidget {
  final List<AiRecommendation>? initialRecommendations;

  const DashboardPage({super.key, this.initialRecommendations});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  List<AiRecommendation> _aiRecommendations = [];

  @override
  void initState() {
    super.initState();
    context.read<PomodoroBloc>().add(LoadDailyForestStatsEvent());
    context.read<TaskBloc>().add(LoadTasksEvent());
    _loadAiRecommendations();
  }

  Future<void> _loadAiRecommendations() async {
    if (widget.initialRecommendations != null) {
      setState(() => _aiRecommendations = List.of(widget.initialRecommendations!));
      return;
    }
    if (!di.sl.isRegistered<SlmEngine>() ||
        !di.sl.isRegistered<SqliteDatabase>()) {
      return;
    }
    try {
      final db = di.sl<SqliteDatabase>();
      final sessions = await db.getRecentPomodoroSessions();
      final limits = await db.getUsageLimits();
      final recs = await di.sl<SlmEngine>().evaluateCognitiveLoad(
        recentSessions: sessions,
        usageLimits: limits,
        upcomingEvents: const [],
      );
      if (mounted) {
        setState(() => _aiRecommendations = recs);
      }
    } catch (_) {
      // Ignorar fallos no críticos en sugerencias locales.
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeDashboard(context),
      const TasksPage(),
      const ForestViewPage(),
      const DigitalWellbeingPage(),
      const WeeklyReportsPage(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 700;
        return Scaffold(
          body: Row(
            children: [
              if (useRail)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectDestination,
                  labelType: NavigationRailLabelType.all,
                  destinations: _railDestinations,
                ),
              Expanded(
                  child: IndexedStack(index: _selectedIndex, children: pages)),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectDestination,
                  destinations: _bottomDestinations,
                ),
          floatingActionButton: _selectedIndex == 0
              ? FloatingActionButton.extended(
                  heroTag: 'dashboard_focus_fab',
                  onPressed: () {
                    final pomodoroBloc = context.read<PomodoroBloc>();
                    final activeTask = _resolveActiveTask(context);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider<PomodoroBloc>.value(
                          value: pomodoroBloc,
                          child: PomodoroTimerPage(
                            taskId: activeTask.id,
                            taskTitle: activeTask.title,
                          ),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Iniciar Enfoque'),
                )
              : null,
        );
      },
    );
  }

  static const _bottomDestinations = [
    NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Inicio'),
    NavigationDestination(
        icon: Icon(Icons.checklist_outlined),
        selectedIcon: Icon(Icons.checklist),
        label: 'Tareas'),
    NavigationDestination(
        icon: Icon(Icons.park_outlined),
        selectedIcon: Icon(Icons.park),
        label: 'Bosque'),
    NavigationDestination(
        icon: Icon(Icons.screen_search_desktop_outlined),
        selectedIcon: Icon(Icons.screen_search_desktop),
        label: 'Bienestar'),
    NavigationDestination(
        icon: Icon(Icons.insights_outlined),
        selectedIcon: Icon(Icons.insights),
        label: 'Reportes'),
  ];

  static const _railDestinations = [
    NavigationRailDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: Text('Inicio')),
    NavigationRailDestination(
        icon: Icon(Icons.checklist_outlined),
        selectedIcon: Icon(Icons.checklist),
        label: Text('Tareas')),
    NavigationRailDestination(
        icon: Icon(Icons.park_outlined),
        selectedIcon: Icon(Icons.park),
        label: Text('Bosque')),
    NavigationRailDestination(
        icon: Icon(Icons.screen_search_desktop_outlined),
        selectedIcon: Icon(Icons.screen_search_desktop),
        label: Text('Bienestar')),
    NavigationRailDestination(
        icon: Icon(Icons.insights_outlined),
        selectedIcon: Icon(Icons.insights),
        label: Text('Reportes')),
  ];

  ({String id, String title}) _resolveActiveTask(BuildContext context) {
    final taskState = context.read<TaskBloc>().state;
    if (taskState is TasksLoadedState) {
      final pending = taskState.tasks.cast<UserTask?>().firstWhere(
            (t) => t != null && !t.isCompleted,
            orElse: () => null,
          );
      if (pending != null) {
        return (id: pending.uuid, title: pending.title);
      }
    }
    return (id: 'task_001', title: 'Desarrollo de App Flutter');
  }

  void _selectDestination(int index) => setState(() => _selectedIndex = index);

  Widget _buildHomeDashboard(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: const Text('Mi Espacio de Enfoque'), centerTitle: true),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: isWide
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildForestCard()),
                              const SizedBox(width: 20),
                              Expanded(child: _buildWellbeingCard()),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildCalendarCard(context),
                          ..._buildAiRecommendationSection(context),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildForestCard(),
                          const SizedBox(height: 20),
                          _buildCalendarCard(context),
                          const SizedBox(height: 20),
                          _buildWellbeingCard(),
                          ..._buildAiRecommendationSection(context),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildAiRecommendationSection(BuildContext context) {
    if (_aiRecommendations.isEmpty) return const [];
    return [
      const SizedBox(height: 20),
      ..._aiRecommendations.map(
        (rec) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AiRecommendationCard(
            recommendation: rec,
            onAccept: () {
              setState(() {
                _aiRecommendations.removeWhere((item) => item.id == rec.id);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    rec.suggestedBreakMinutes > 0
                        ? 'Pausa de ${rec.suggestedBreakMinutes} min programada. Cuida tu bienestar.'
                        : 'Sugerencia aplicada: ${rec.title}',
                  ),
                ),
              );
            },
            onDismiss: () {
              setState(() {
                _aiRecommendations.removeWhere((item) => item.id == rec.id);
              });
            },
          ),
        ),
      ),
    ];
  }

  Widget _buildForestCard() {
    return BlocBuilder<PomodoroBloc, PomodoroState>(
      builder: (context, state) {
        if (state is PomodoroInitialState || state is PomodoroSyncingState) {
          return const DashboardCardSkeleton();
        }
        if (state is PomodoroErrorState) {
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
                child: Icon(Icons.error_outline,
                    color: Theme.of(context).colorScheme.error),
              ),
              title: const Text('Tu Bosque Hoy',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(state.message),
              trailing: TextButton(
                onPressed: () => context
                    .read<PomodoroBloc>()
                    .add(LoadDailyForestStatsEvent()),
                child: const Text('Reintentar'),
              ),
            ),
          );
        }
        final stats = state is DailyForestStatsLoadedState ? state : null;
        final theme = Theme.of(context);
        return Card(
          color: theme.colorScheme.primaryContainer,
          child: ListTile(
            contentPadding: const EdgeInsets.all(20),
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.surface,
              child: Icon(Icons.park, color: theme.colorScheme.primary),
            ),
            title: Semantics(
              header: true,
              child: Text(
                'Tu Bosque Hoy',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            subtitle: Text(
              stats == null || stats.treesPlanted == 0
                  ? 'Aún no has plantado árboles hoy. ¡Inicia una sesión Pomodoro!'
                  : '${stats.treesPlanted} árboles plantados (${stats.focusMinutes} min de enfoque)',
              style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalendarCard(BuildContext context) {
    return BlocBuilder<CalendarSyncBloc, CalendarSyncState>(
      builder: (context, state) {
        if (state is CalendarSyncLoadingState) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Google Calendar',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 12),
                  LinearProgressIndicator(
                    semanticsLabel: 'Sincronizando con Google Calendar',
                  ),
                  SizedBox(height: 8),
                  Text('Evaluando disponibilidad en tu agenda...'),
                ],
              ),
            ),
          );
        }
        if (state is ProposalGeneratedState) {
          final proposal = state.proposal;
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const Icon(Icons.calendar_today),
              title: Text(proposal.hasConflict
                  ? 'Conflicto de tiempo detectado'
                  : 'Próximo bloque de enfoque'),
              subtitle: Text(
                  '${_formatTime(proposal.proposedStart)} - ${_formatTime(proposal.proposedEnd)} | ${proposal.taskTitle}\n${proposal.xaiReasoning}'),
              trailing: FilledButton(
                onPressed: () => context
                    .read<CalendarSyncBloc>()
                    .add(ConfirmScheduleProposalEvent(proposal)),
                child: Text(proposal.hasConflict ? 'Resolver' : 'Agendar'),
              ),
            ),
          );
        }
        if (state is ScheduleConfirmedState) {
          return Card(
              child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(Icons.event_available,
                      color: Theme.of(context).colorScheme.primary),
                  title: const Text('Bloque agendado'),
                  subtitle: Text(state.message)));
        }
        if (state is CalendarSyncErrorState) {
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(Icons.sync_problem,
                  color: Theme.of(context).colorScheme.error),
              title: const Text('Error en Google Calendar'),
              subtitle: Text(state.message),
              trailing: FilledButton.tonal(
                onPressed: () => _requestDefaultSchedule(context),
                child: const Text('Reintentar'),
              ),
            ),
          );
        }
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.event_note_outlined),
            title: const Text('Sin bloques de enfoque agendados'),
            subtitle: const Text(
                'Conecta tu Google Calendar para buscar un espacio libre y proteger tu tiempo.'),
            trailing: FilledButton(
              onPressed: () => _requestDefaultSchedule(context),
              child: const Text('Buscar horario'),
            ),
          ),
        );
      },
    );
  }

  void _requestDefaultSchedule(BuildContext context) {
    final activeTask = _resolveActiveTask(context);
    context.read<CalendarSyncBloc>().add(RequestFocusBlockScheduleEvent(
          taskId: activeTask.id,
          taskTitle: activeTask.title,
          durationMinutes: 25,
          preferredStart: DateTime.now(),
        ));
  }

  Widget _buildWellbeingCard() {
    return BlocBuilder<DigitalWellbeingBloc, DigitalWellbeingState>(
      builder: (context, state) {
        if (state is WellbeingLoadedState) {
          final limitedApps =
              state.appUsages.where((app) => app.limitMinutes > 0);
          final totalLimit =
              limitedApps.fold<int>(0, (sum, app) => sum + app.limitMinutes);
          final progress = totalLimit == 0
              ? 0.0
              : (state.totalScreenTimeMinutes / totalLimit).clamp(0.0, 1.0);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bienestar Digital',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${state.totalScreenTimeMinutes} min consumidos hoy'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      semanticsLabel: 'Progreso de tiempo de pantalla hoy',
                      semanticsValue: '${(progress * 100).round()}%',
                    ),
                  ]),
            ),
          );
        }
        if (state is WellbeingErrorState) {
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: Icon(Icons.warning_amber_rounded,
                  color: Theme.of(context).colorScheme.error),
              title: const Text('Bienestar Digital'),
              subtitle: Text(state.message),
            ),
          );
        }
        return const DashboardCardSkeleton();
      },
    );
  }

  String _formatTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}
