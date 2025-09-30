import 'package:flutter/material.dart';

class AccessibilityUtils {
  // Semantic labels for screen readers
  static const String taskCompleteLabel = 'Mark task as complete';
  static const String taskIncompleteLabel = 'Mark task as incomplete';
  static const String deleteTaskLabel = 'Delete task';
  static const String addTaskLabel = 'Add new task';
  static const String voiceInputLabel = 'Record voice input for task';
  static const String searchLabel = 'Search tasks';
  static const String filterLabel = 'Filter tasks';
  static const String settingsLabel = 'Open settings';

  // Get semantic label for priority
  static String getPriorityLabel(String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return 'Low priority task';
      case 'medium':
        return 'Medium priority task';
      case 'high':
        return 'High priority task';
      case 'urgent':
        return 'Urgent priority task';
      default:
        return 'Task';
    }
  }

  // Get semantic label for category
  static String getCategoryLabel(String category) {
    return '${category[0].toUpperCase()}${category.substring(1)} category';
  }

  // Announce to screen reader
  static void announce(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}