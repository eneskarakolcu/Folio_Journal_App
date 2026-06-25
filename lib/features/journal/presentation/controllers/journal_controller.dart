import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../ai_assistant/gemini_service.dart';
import '../../data/journal_model.dart';

/// Maksimum günlük içerik uzunluğu (karakter)
const int _maxJournalLength = 10000;

final journalControllerProvider = StateNotifierProvider<JournalController, AsyncValue<void>>((ref) {
  return JournalController(ref);
});

class JournalController extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  JournalController(this._ref) : super(const AsyncData(null));

  Future<void> saveJournal(String content, {DateTime? selectedDate}) async {
    // İçerik validasyonu
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      state = AsyncError('Günlük içeriği boş olamaz.', StackTrace.current);
      return;
    }
    
    if (trimmedContent.length > _maxJournalLength) {
      state = AsyncError(
        'Günlük içeriği çok uzun. Maksimum $_maxJournalLength karakter.',
        StackTrace.current,
      );
      return;
    }

    state = const AsyncLoading();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        state = AsyncError('Kullanıcı oturumu bulunamadı. Lütfen tekrar giriş yapın.', StackTrace.current);
        return;
      }

      final geminiService = _ref.read(geminiServiceProvider);
      Map<String, dynamic> aiAnalysis;

      try {
        aiAnalysis = await geminiService.analyzeJournal(trimmedContent);
      } catch (e) {
        // Fallback mekanizması: Yapay zeka analizi başarısız olursa
        aiAnalysis = {
          'title': 'İsimsiz Günlük',
          'emotion_tag': 'Nötr',
          'energy_score': 5,
        };
      }

      final firestore = FirebaseFirestore.instance;
      final docRef = firestore.collection('users').doc(user.uid).collection('journals').doc();

      final targetDate = selectedDate ?? DateTime.now();
      final journal = JournalModel(
        id: docRef.id,
        content: trimmedContent,
        title: (aiAnalysis['title'] as String?) ?? 'İsimsiz Günlük',
        date: targetDate,
        emotionTag: (aiAnalysis['emotion_tag'] as String?) ?? 'Nötr',
        energyScore: _parseEnergyScore(aiAnalysis['energy_score']),
        createdAt: DateTime.now(),
      );

      await docRef.set(journal.toJson());
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError('Günlük kaydedilirken bir hata oluştu: $e', StackTrace.current);
    }
  }

  Future<void> deleteJournal(String journalId) async {
    state = const AsyncLoading();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        state = AsyncError('Kullanıcı oturumu bulunamadı. Lütfen tekrar giriş yapın.', StackTrace.current);
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('journals')
          .doc(journalId)
          .delete();

      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError('Günlük silinirken bir hata oluştu: $e', StackTrace.current);
    }
  }

  /// energy_score'u güvenli şekilde int'e çevirir ve 1-10 aralığına sınırlar
  int _parseEnergyScore(dynamic value) {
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
}
