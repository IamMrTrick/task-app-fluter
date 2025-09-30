import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';

class TaskDetailScreen extends StatefulWidget {
  final Task task;

  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late String _selectedPriority;
  late String _selectedCategory;
  late DateTime? _dueDate;
  late bool _completed;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController = TextEditingController(text: widget.task.description ?? '');
    _selectedPriority = widget.task.priority;
    _selectedCategory = widget.task.category;
    _dueDate = widget.task.dueDate;
    _completed = widget.task.completed;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title cannot be empty')),
      );
      return;
    }

    final updatedTask = widget.task.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      priority: _selectedPriority,
      category: _selectedCategory,
      dueDate: _dueDate,
      completed: _completed,
    );

    final success = await context.read<TaskProvider>().updateTask(
          widget.task.id!,
          updatedTask,
        );

    if (success && mounted) {
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task updated successfully')),
      );
    }
  }

  Future<void> _deleteTask() async {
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

    if (confirmed == true && mounted) {
      final success = await context.read<TaskProvider>().deleteTask(widget.task.id!);
      if (success && mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'Task Details'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            ),
          if (_isEditing)
            TextButton(
              onPressed: _saveTask,
              child: const Text('Save'),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteTask,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await context.read<TaskProvider>().toggleTask(widget.task.id!);
                        setState(() {
                          _completed = !_completed;
                        });
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _completed
                                ? AppTheme.getPriorityColor(_selectedPriority)
                                : Colors.grey,
                            width: 2,
                          ),
                          color: _completed
                              ? AppTheme.getPriorityColor(_selectedPriority)
                              : Colors.transparent,
                        ),
                        child: _completed
                            ? const Icon(Icons.check, size: 20, color: Colors.white)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _completed ? 'Completed' : 'Active',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_completed && widget.task.completedAt != null)
                            Text(
                              'Completed on ${_formatDate(widget.task.completedAt!)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            if (_isEditing)
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                ),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              )
            else
              Text(
                widget.task.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 16),

            // Description
            if (_isEditing)
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                ),
                maxLines: 5,
              )
            else if (widget.task.description != null)
              Text(
                widget.task.description!,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                  height: 1.5,
                ),
              ),
            const SizedBox(height: 24),

            // Priority
            Text(
              'Priority',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            if (_isEditing)
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Low'),
                    selected: _selectedPriority == 'low',
                    onSelected: (_) => setState(() => _selectedPriority = 'low'),
                    selectedColor: AppTheme.lowPriority.withOpacity(0.2),
                    side: BorderSide(color: AppTheme.lowPriority),
                  ),
                  ChoiceChip(
                    label: const Text('Medium'),
                    selected: _selectedPriority == 'medium',
                    onSelected: (_) => setState(() => _selectedPriority = 'medium'),
                    selectedColor: AppTheme.mediumPriority.withOpacity(0.2),
                    side: BorderSide(color: AppTheme.mediumPriority),
                  ),
                  ChoiceChip(
                    label: const Text('High'),
                    selected: _selectedPriority == 'high',
                    onSelected: (_) => setState(() => _selectedPriority = 'high'),
                    selectedColor: AppTheme.highPriority.withOpacity(0.2),
                    side: BorderSide(color: AppTheme.highPriority),
                  ),
                  ChoiceChip(
                    label: const Text('Urgent'),
                    selected: _selectedPriority == 'urgent',
                    onSelected: (_) => setState(() => _selectedPriority = 'urgent'),
                    selectedColor: AppTheme.urgentPriority.withOpacity(0.2),
                    side: BorderSide(color: AppTheme.urgentPriority),
                  ),
                ],
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.getPriorityColor(_selectedPriority).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.getPriorityColor(_selectedPriority),
                  ),
                ),
                child: Text(
                  _selectedPriority.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getPriorityColor(_selectedPriority),
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Category
            Text(
              'Category',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            if (_isEditing)
              Wrap(
                spacing: 8,
                children: [
                  _buildCategoryChip('work', Icons.work_outline),
                  _buildCategoryChip('personal', Icons.person_outline),
                  _buildCategoryChip('shopping', Icons.shopping_cart_outlined),
                  _buildCategoryChip('health', Icons.favorite_outline),
                  _buildCategoryChip('finance', Icons.attach_money),
                  _buildCategoryChip('other', Icons.more_horiz),
                ],
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_getCategoryIcon(_selectedCategory), size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _selectedCategory[0].toUpperCase() + _selectedCategory.substring(1),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),

            // Due Date
            Text(
              'Due Date',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            if (_isEditing)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(_dueDate == null
                    ? 'Set due date'
                    : _formatDate(_dueDate!)),
                trailing: _dueDate != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _dueDate = null),
                      )
                    : null,
                onTap: _pickDate,
              )
            else if (_dueDate != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      _formatDate(_dueDate!),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'No due date set',
                style: TextStyle(color: Colors.grey[600]),
              ),
            const SizedBox(height: 24),

            // Metadata
            Text(
              'Created',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatDate(widget.task.createdAt),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String category, IconData icon) {
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(category[0].toUpperCase() + category.substring(1)),
        ],
      ),
      selected: _selectedCategory == category,
      onSelected: (_) => setState(() => _selectedCategory = category),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'work':
        return Icons.work_outline;
      case 'personal':
        return Icons.person_outline;
      case 'shopping':
        return Icons.shopping_cart_outlined;
      case 'health':
        return Icons.favorite_outline;
      case 'finance':
        return Icons.attach_money;
      default:
        return Icons.more_horiz;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}