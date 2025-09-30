import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../widgets/task_card.dart';
import '../widgets/voice_input_button.dart';
import '../utils/page_transitions.dart';
import 'add_task_screen.dart';
import 'bulk_add_tasks_screen.dart';
import 'task_detail_screen.dart';
import 'settings_screen.dart';
import 'search_screen.dart';
import 'login_screen.dart';
import 'calendar_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTasks();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final auth = context.read<AuthProvider>();
    final tasks = context.read<TaskProvider>();
    if (auth.user != null) {
      tasks.setToken(auth.user!.token);
      await tasks.loadTasks();
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
            Consumer<AuthProvider>(
              builder: (context, auth, _) {
                return Text(
                  'Hi, ${auth.user?.name ?? "User"}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                );
              },
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => Navigator.push(
              context,
              SlideUpRoute(page: const CalendarScreen()),
            ),
            tooltip: 'Calendar View',
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
              context,
              FadeRoute(page: const SearchScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterSheet(),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              SlideUpRoute(page: const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, taskProvider, _) {
          if (taskProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTaskList(taskProvider.tasks, false),
              _buildTaskList(taskProvider.completedTasks, true),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VoiceInputButton(
            onTranscribed: (text) => _handleVoiceInput(text),
          ),
          const SizedBox(height: 16),
          FloatingActionButton.extended(
            heroTag: 'bulk_add',
            onPressed: () async {
              final result = await Navigator.push(
                context,
                SlideUpRoute(page: const BulkAddTasksScreen()),
              );
              if (result == true) {
                _loadTasks();
              }
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('AI Bulk Add'),
            backgroundColor: Colors.deepPurple,
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'add_task',
            onPressed: () async {
              final result = await Navigator.push(
                context,
                SlideUpRoute(page: const AddTaskScreen()),
              );
              if (result == true) {
                _loadTasks();
              }
            },
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(List tasks, bool isCompleted) {
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCompleted ? Icons.check_circle_outline : Icons.inbox_outlined,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              isCompleted ? 'No completed tasks yet' : 'No tasks yet',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[400],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isCompleted ? 'Complete some tasks to see them here' : 'Tap + to add a new task',
              style: TextStyle(color: Colors.grey[400]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTasks,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          return TaskCard(
            task: tasks[index],
            onTap: () => _handleTaskTap(tasks[index]),
            onToggle: () => _handleToggleTask(tasks[index].id),
            onDelete: () => _handleDeleteTask(tasks[index].id),
          );
        },
      ),
    );
  }

  void _handleTaskTap(task) async {
    final result = await Navigator.push(
      context,
      SlideUpRoute(page: TaskDetailScreen(task: task)),
    );
    if (result == true) {
      _loadTasks();
    }
  }

  Future<void> _handleToggleTask(String id) async {
    await context.read<TaskProvider>().toggleTask(id);
  }

  Future<void> _handleDeleteTask(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<TaskProvider>().deleteTask(id);
    }
  }

  Future<void> _handleVoiceInput(String text) async {
    final taskProvider = context.read<TaskProvider>();
    final tasks = await taskProvider.parseTasksFromText(text);

    if (tasks != null && tasks.isNotEmpty && mounted) {
      for (var task in tasks) {
        await taskProvider.createTask(task);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${tasks.length} task(s) from voice')),
      );
    }
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter Tasks',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: true,
                    onSelected: (_) {
                      context.read<TaskProvider>().clearFilters();
                      Navigator.pop(context);
                    },
                  ),
                  FilterChip(
                    label: const Text('Work'),
                    selected: false,
                    onSelected: (_) {
                      context.read<TaskProvider>().setCategoryFilter('work');
                      Navigator.pop(context);
                    },
                  ),
                  FilterChip(
                    label: const Text('Personal'),
                    selected: false,
                    onSelected: (_) {
                      context.read<TaskProvider>().setCategoryFilter('personal');
                      Navigator.pop(context);
                    },
                  ),
                  FilterChip(
                    label: const Text('Urgent'),
                    selected: false,
                    onSelected: (_) {
                      context.read<TaskProvider>().setPriorityFilter('urgent');
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}