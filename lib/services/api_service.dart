import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task.dart';
import '../models/user.dart';

class ApiService {
  // For local development (computer browser)
  // static const String baseUrl = 'http://localhost:3000/api';

  // For testing on phone - YOUR COMPUTER'S IP
  static const String baseUrl = 'http://10.10.8.83:3000/api';

  // For Android emulator
  // static const String baseUrl = 'http://10.0.2.2:3000/api';

  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // Auth endpoints
  Future<User> register(String name, String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final user = User.fromJson(data['user'], data['token']);
      _token = data['token'];
      return user;
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Registration failed');
    }
  }

  Future<User> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final user = User.fromJson(data['user'], data['token']);
      _token = data['token'];
      return user;
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['error'] ?? 'Login failed');
    }
  }

  // Task endpoints
  Future<List<Task>> getTasks({String? category, String? priority, bool? completed}) async {
    var uri = Uri.parse('$baseUrl/tasks');
    final queryParams = <String, String>{};
    if (category != null) queryParams['category'] = category;
    if (priority != null) queryParams['priority'] = priority;
    if (completed != null) queryParams['completed'] = completed.toString();

    if (queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Task.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load tasks');
    }
  }

  Future<Task> getTask(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/tasks/$id'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load task');
    }
  }

  Future<Task> createTask(Task task) async {
    final response = await http.post(
      Uri.parse('$baseUrl/tasks'),
      headers: _headers,
      body: jsonEncode(task.toJson()),
    );

    if (response.statusCode == 201) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create task');
    }
  }

  Future<Task> updateTask(String id, Task task) async {
    final response = await http.put(
      Uri.parse('$baseUrl/tasks/$id'),
      headers: _headers,
      body: jsonEncode(task.toJson()),
    );

    if (response.statusCode == 200) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update task');
    }
  }

  Future<void> deleteTask(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/tasks/$id'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete task');
    }
  }

  Future<Task> toggleTaskComplete(String id) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/tasks/$id/toggle'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to toggle task');
    }
  }

  // AI endpoints
  Future<String> transcribeAudio(String audioPath) async {
    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/ai/transcribe'));
    request.headers['Authorization'] = 'Bearer $_token';
    request.files.add(await http.MultipartFile.fromPath('audio', audioPath));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['text'];
    } else {
      throw Exception('Failed to transcribe audio');
    }
  }

  Future<List<Task>> parseTasksFromText(String text) async {
    final response = await http.post(
      Uri.parse('$baseUrl/ai/parse-tasks'),
      headers: _headers,
      body: jsonEncode({'text': text}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> tasks = data['tasks'];
      return tasks.map((json) => Task.fromJson(json)).toList();
    } else {
      throw Exception('Failed to parse tasks');
    }
  }

  Future<Map<String, dynamic>> getSuggestions(List<Task> tasks) async {
    final response = await http.post(
      Uri.parse('$baseUrl/ai/suggest'),
      headers: _headers,
      body: jsonEncode({'tasks': tasks.map((t) => t.toJson()).toList()}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get suggestions');
    }
  }
}