import 'package:cloud_firestore/cloud_firestore.dart';

class JournalModel {
  final String id;
  final String content;
  final String title;
  final DateTime date;
  final String emotionTag;
  final int energyScore;
  final DateTime createdAt;

  JournalModel({
    required this.id,
    required this.content,
    required this.title,
    required this.date,
    required this.emotionTag,
    required this.energyScore,
    required this.createdAt,
  });

  /// Null-safe JSON deserialization.
  /// Firestore'dan gelen verilerde eksik alan varsa varsayılan değerler kullanılır.
  factory JournalModel.fromJson(Map<String, dynamic> json) {
    return JournalModel(
      id: (json['id'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'İsimsiz Günlük',
      date: _parseTimestamp(json['date']),
      emotionTag: (json['emotionTag'] as String?) ?? 'Nötr',
      energyScore: _parseEnergyScore(json['energyScore']),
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

  /// energyScore'u güvenli şekilde parse eder (1-10 aralığına sınırlar)
  static int _parseEnergyScore(dynamic value) {
    int score;
    if (value is int) {
      score = value;
    } else if (value is double) {
      score = value.round();
    } else if (value is String) {
      score = int.tryParse(value) ?? 5;
    } else {
      score = 5;
    }
    return score.clamp(1, 10);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'title': title,
      'date': Timestamp.fromDate(date),
      'emotionTag': emotionTag,
      'energyScore': energyScore,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  JournalModel copyWith({
    String? id,
    String? content,
    String? title,
    DateTime? date,
    String? emotionTag,
    int? energyScore,
    DateTime? createdAt,
  }) {
    return JournalModel(
      id: id ?? this.id,
      content: content ?? this.content,
      title: title ?? this.title,
      date: date ?? this.date,
      emotionTag: emotionTag ?? this.emotionTag,
      energyScore: energyScore ?? this.energyScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
