import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String taskText;
  final bool isCompleted;
  final DateTime date;
  final DateTime createdAt;

  TaskModel({
    required this.id,
    required this.taskText,
    required this.isCompleted,
    required this.date,
    required this.createdAt,
  });

  /// Null-safe JSON deserialization
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: (json['id'] as String?) ?? '',
      taskText: (json['taskText'] as String?) ?? '',
      isCompleted: (json['isCompleted'] as bool?) ?? false,
      date: _parseTimestamp(json['date']),
      createdAt: _parseTimestamp(json['createdAt']),
    );
  }

  /// Timestamp veya DateTime formatlarını güvenli şekilde parse eder
  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is DateTime) {
      return value;
    } else if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskText': taskText,
      'isCompleted': isCompleted,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
