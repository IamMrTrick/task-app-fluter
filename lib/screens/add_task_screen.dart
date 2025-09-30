import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _promptController = TextEditingController();

  String _selectedPriority = 'medium';
  String _selectedCategory = 'other';
  DateTime? _dueDate;
  bool _isParsingPrompt = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _parsePrompt() async {
    if (_promptController.text.trim().isEmpty) return;

    setState(() {
      _isParsingPrompt = true;
    });

    try {
      final taskProvider = context.read<TaskProvider>();
      final tasks = await taskProvider.parseTasksFromText(_promptController.text);

      if (tasks != null && tasks.isNotEmpty && mounted) {
        final parsedTask = tasks.first;

        setState(() {
          _titleController.text = parsedTask.title;
          _descriptionController.text = parsedTask.description ?? '';
          _selectedPriority = parsedTask.priority ?? 'medium';
          _selectedCategory = parsedTask.category ?? 'other';
          _dueDate = parsedTask.dueDate;
          _isParsingPrompt = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ Task auto-filled by AI! Review and save.'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        setState(() {
          _isParsingPrompt = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not parse the prompt')),
        );
      }
    } catch (e) {
      setState(() {
        _isParsingPrompt = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _saveTask() async {
    if (_formKey.currentState!.validate()) {
      final task = Task(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        priority: _selectedPriority,
        category: _selectedCategory,
        dueDate: _dueDate,
      );

      final success = await context.read<TaskProvider>().createTask(task);

      if (success && mounted) {
        Navigator.of(context).pop(true);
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
        title: const Text('New Task'),
        actions: [
          TextButton(
            onPressed: _saveTask,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // AI Prompt Section
            Card(
              elevation: 0,
              color: AppTheme.secondaryColor.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'AI Smart Fill',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _promptController,
                      decoration: InputDecoration(
                        hintText: 'e.g., "Buy groceries tomorrow high priority"',
                        hintStyle: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        border: InputBorder.none,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      maxLines: 2,
                      enabled: !_isParsingPrompt,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isParsingPrompt ? null : _parsePrompt,
                        icon: _isParsingPrompt
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_fix_high, size: 18),
                        label: Text(_isParsingPrompt ? 'Parsing...' : 'Auto-Fill with AI'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondaryColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Or fill manually:',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'What needs to be done?',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Add more details...',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            Text(
              'Priority',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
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
            ),
            const SizedBox(height: 24),
            Text(
              'Category',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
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
            ),
            const SizedBox(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(_dueDate == null
                  ? 'Set due date'
                  : 'Due: ${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}'),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : null,
              onTap: _pickDate,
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
}