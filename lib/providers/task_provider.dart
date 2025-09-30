import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/api_service.dart';

class TaskProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _error;
  String? _filter;
  String? _categoryFilter;
  String? _priorityFilter;

  List<Task> get tasks {
    var filtered = _tasks;

    if (_filter != null) {
      filtered = filtered.where((task) => !task.completed).toList();
    }

    if (_categoryFilter != null) {
      filtered = filtered.where((task) => task.category == _categoryFilter).toList();
    }

    if (_priorityFilter != null) {
      filtered = filtered.where((task) => task.priority == _priorityFilter).toList();
    }

    return filtered;
  }

  List<Task> get completedTasks => _tasks.where((task) => task.completed).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  void setToken(String token) {
    _apiService.setToken(token);
  }

  Future<void> loadTasks() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _tasks = await _apiService.getTasks();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createTask(Task task) async {
    try {
      final newTask = await _apiService.createTask(task);
      _tasks.insert(0, newTask);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask(String id, Task task) async {
    try {
      final updatedTask = await _apiService.updateTask(id, task);
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        _tasks[index] = updatedTask;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    try {
      await _apiService.deleteTask(id);
      _tasks.removeWhere((t) => t.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleTask(String id) async {
    try {
      final updatedTask = await _apiService.toggleTaskComplete(id);
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        _tasks[index] = updatedTask;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<String?> transcribeAudio(String path) async {
    try {
      return await _apiService.transcribeAudio(path);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<List<Task>?> parseTasksFromText(String text) async {
    try {
      return await _apiService.parseTasksFromText(text);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  void setFilter(String? filter) {
    _filter = filter;
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    _categoryFilter = category;
    notifyListeners();
  }

  void setPriorityFilter(String? priority) {
    _priorityFilter = priority;
    notifyListeners();
  }

  void clearFilters() {
    _filter = null;
    _categoryFilter = null;
    _priorityFilter = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}