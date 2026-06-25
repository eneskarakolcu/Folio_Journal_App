import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../tasks/presentation/pages/tasks_tab.dart';
import '../controllers/journal_controller.dart';
import '../../data/journal_model.dart';
import '../../../journal/presentation/pages/calendar_tab.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/providers/locale_provider.dart';

final userProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value(null);

  return FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots().map((doc) => doc.data());
});

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  void _showJournalDetails(BuildContext context, WidgetRef ref, JournalModel journal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Color(0xFFFCF9F4),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF6F4627).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              journal.title,
              style: GoogleFonts.playfairDisplay(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF4F0E8), Color(0xFFE8E0D5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6F4627).withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    '${journal.emotionTag} • Enerji: ${journal.energyScore}/10',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6F4627),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('dd.MM.yyyy').format(journal.date),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: const Color(0xFF2C2520).withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  tooltip: 'Günlüğü Sil',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Günlüğü Sil'),
                        content: const Text('Bu günlüğü silmek istediğinize emin misiniz? Bu işlem geri alınamaz.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('İptal'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Sil', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && context.mounted) {
                      ref.read(journalControllerProvider.notifier).deleteJournal(journal.id);
                      Navigator.pop(context); // Bottom sheet'i kapat
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Günlük başarıyla silindi.'),
                          backgroundColor: Color(0xFF6F4627),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Text(
                  journal.content,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    height: 1.8,
                    color: const Color(0xFF2C2520).withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider);
    final journalsAsync = ref.watch(journalsProvider);
    final tasksAsync = ref.watch(tasksProvider);
    final today = DateTime.now();
    final dateFormatted = "${today.day.toString().padLeft(2, '0')}.${today.month.toString().padLeft(2, '0')}.${today.year}";

    final currentLocale = ref.watch(localeProvider);

    String getGreeting() {
      final hour = today.hour;
      if (hour >= 6 && hour < 12) {
        return translate(currentLocale, 'greeting_morning');
      } else if (hour >= 12 && hour < 18) {
        return translate(currentLocale, 'greeting_afternoon');
      } else {
        return translate(currentLocale, 'greeting_evening');
      }
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: userProfile.when(
                    data: (data) {
                      final name = (data?['name'] as String?) ?? 'Misafir';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateFormatted,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: const Color(0xFF6F4627).withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${getGreeting()}, $name',
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF2C2520),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      );
                    },
                    loading: () => Text('${getGreeting()}...', style: GoogleFonts.playfairDisplay(fontSize: 32)),
                    error: (_, __) => Text(getGreeting(), style: GoogleFonts.playfairDisplay(fontSize: 32)),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6F4627).withValues(alpha: 0.08),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: Color(0xFF6F4627)),
                ),
              ],
            ),
            const SizedBox(height: 36),

            // Write Journal Card (Premium Design)
            InkWell(
              onTap: () => context.push('/journal_entry'),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8B5A33), Color(0xFF5A351D)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6F4627).withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Watermark icon arka plan
                    Positioned(
                      right: -20,
                      bottom: -20,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 140,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 28),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            translate(currentLocale, 'how_are_you_today'),
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 24,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            translate(currentLocale, 'write_your_thoughts'),
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.8),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),

            Text(
              translate(currentLocale, 'todays_tasks'),
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 16),
            tasksAsync.when(
              data: (tasks) {
                // Bugünün görevleri (Tamamlananlar dahil, en son eklenen 3 tane)
                final todayTasks = tasks.where((t) {
                  return t.date.year == today.year &&
                         t.date.month == today.month &&
                         t.date.day == today.day;
                }).take(3).toList();

                if (todayTasks.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6F4627).withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline, color: const Color(0xFF2C2520).withValues(alpha: 0.3)),
                        const SizedBox(width: 16),
                        Text(
                          translate(currentLocale, 'no_tasks_today'),
                          style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF2C2520).withValues(alpha: 0.6)),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: todayTasks.map((task) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () async {
                        // Ana sayfadan görevi direkt tamamla/geri al
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .collection('tasks')
                              .doc(task.id)
                              .update({'isCompleted': !task.isCompleted});
                        }
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: task.isCompleted ? const Color(0xFFFCF9F4).withValues(alpha: 0.8) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: task.isCompleted ? [] : [
                            BoxShadow(
                              color: const Color(0xFF6F4627).withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: task.isCompleted 
                                ? Colors.transparent 
                                : const Color(0xFF6F4627).withValues(alpha: 0.05),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              task.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, 
                              size: 22, 
                              color: task.isCompleted ? const Color(0xFF6F4627) : const Color(0xFF6F4627).withValues(alpha: 0.4),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                task.taskText,
                                style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: task.isCompleted ? FontWeight.normal : FontWeight.w500,
                                  color: task.isCompleted ? const Color(0xFF2C2520).withValues(alpha: 0.4) : const Color(0xFF2C2520),
                                  decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFE57373)),
                              onPressed: () async {
                                final user = FirebaseAuth.instance.currentUser;
                                if (user != null) {
                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(user.uid)
                                      .collection('tasks')
                                      .doc(task.id)
                                      .delete();
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  )).toList(),
                );
              },
              loading: () => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(child: CircularProgressIndicator(color: Color(0xFF6F4627), strokeWidth: 2)),
              ),
              error: (_, __) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('Görevler yüklenemedi.'),
              ),
            ),
            const SizedBox(height: 24),

            // Recent Journals — Firebase'den gerçek veriler
            Text(
              translate(currentLocale, 'recent_journals'),
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: journalsAsync.when(
                data: (journals) {
                  if (journals.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF6F4627).withValues(alpha: 0.05)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6F4627).withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_stories_rounded, size: 48, color: const Color(0xFF6F4627).withValues(alpha: 0.15)),
                            const SizedBox(height: 12),
                            Text(
                              translate(currentLocale, 'no_journals_yet'),
                              style: GoogleFonts.inter(
                                color: const Color(0xFF2C2520).withValues(alpha: 0.5),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Son 5 günlüğü göster
                  final recentJournals = journals.take(5).toList();
                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: recentJournals.length,
                    itemBuilder: (context, index) {
                      final journal = recentJournals[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => _showJournalDetails(context, ref, journal),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6F4627).withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border.all(color: const Color(0xFF6F4627).withValues(alpha: 0.05)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF6F4627).withValues(alpha: 0.15),
                                        const Color(0xFF6F4627).withValues(alpha: 0.05)
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.bookmark_outline_rounded, size: 22, color: Color(0xFF6F4627)),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        journal.title,
                                        style: GoogleFonts.playfairDisplay(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF2C2520),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${journal.emotionTag} • ${journal.date.day.toString().padLeft(2, '0')}.${journal.date.month.toString().padLeft(2, '0')}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: const Color(0xFF6F4627).withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.chevron_right_rounded, color: const Color(0xFF6F4627).withValues(alpha: 0.4)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6F4627))),
                error: (_, __) => const Center(child: Text('Günlükler yüklenemedi.')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
