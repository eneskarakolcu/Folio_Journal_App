import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../ai_assistant/gemini_service.dart';
import '../../../journal/presentation/pages/calendar_tab.dart';
import '../../../tasks/presentation/pages/tasks_tab.dart';

final weeklyAnalysisProvider = FutureProvider.autoDispose<String>((ref) async {
  final geminiService = ref.read(geminiServiceProvider);
  
  if (!geminiService.isApiKeyConfigured) {
    return "Yapay zeka bağlantısı yapılandırılmamış. Lütfen API anahtarını ayarlayın.";
  }
  
  final journals = await ref.read(journalsProvider.future);

  final now = DateTime.now();
  final oneWeekAgo = now.subtract(const Duration(days: 7));
  
  final recentJournals = journals
      .where((j) => j.date.isAfter(oneWeekAgo))
      .map((j) => "Başlık: ${j.title}, Duygu: ${j.emotionTag}, Enerji: ${j.energyScore}, İçerik: ${j.content}")
      .toList();

  return geminiService.getWeeklyAnalysis(recentJournals);
});

class AnalyticsTab extends ConsumerWidget {
  const AnalyticsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysisAsync = ref.watch(weeklyAnalysisProvider);
    final journalsAsync = ref.watch(journalsProvider);
    final tasksAsync = ref.watch(tasksProvider);

    final now = DateTime.now();
    final oneWeekAgo = now.subtract(const Duration(days: 7));

    int totalJournalsThisWeek = 0;
    if (journalsAsync.hasValue && journalsAsync.value != null) {
      totalJournalsThisWeek = journalsAsync.value!
          .where((j) => j.date.isAfter(oneWeekAgo))
          .length;
    }

    int completedTasksThisWeek = 0;
    if (tasksAsync.hasValue && tasksAsync.value != null) {
      completedTasksThisWeek = tasksAsync.value!
          .where((t) => t.isCompleted && t.date.isAfter(oneWeekAgo))
          .length;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Haftalık Analiz',
              style: TextStyle(
                fontFamily: 'Serif',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 24),

            // Story-like Container
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0E8), // Eski sayfa hissi
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2C2520).withValues(alpha: 0.05),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: analysisAsync.when(
                    data: (analysis) => Text(
                      analysis,
                      style: const TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 18,
                        height: 1.8,
                        color: Color(0xFF2C2520),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Column(
                          children: [
                            CircularProgressIndicator(color: Color(0xFF6F4627)),
                            SizedBox(height: 16),
                            Text('Haftalık analiz hazırlanıyor...', style: TextStyle(fontFamily: 'Serif')),
                          ],
                        ),
                      ),
                    ),
                    error: (e, _) => Center(
                      child: Text(
                        'Analiz alınamadı:\n$e',
                        style: const TextStyle(fontFamily: 'Serif', color: Colors.red),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Stats Row
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'Yazılan Günlük',
                    value: totalJournalsThisWeek.toString(),
                    icon: Icons.edit_note_rounded,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    title: 'Tamamlanan Görev',
                    value: completedTasksThisWeek.toString(),
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({required String title, required String value, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF6F4627),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFFCF9F4), size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Serif',
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFCF9F4),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Sans-Serif',
              fontSize: 12,
              color: const Color(0xFFFCF9F4).withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
