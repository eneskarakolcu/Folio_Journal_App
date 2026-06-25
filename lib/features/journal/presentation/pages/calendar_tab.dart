import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../data/journal_model.dart';
import '../controllers/journal_controller.dart';

final journalsProvider = StreamProvider<List<JournalModel>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value([]);
  
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('journals')
      .orderBy('date', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => JournalModel.fromJson(doc.data())).toList();
  });
});

class CalendarTab extends ConsumerStatefulWidget {
  const CalendarTab({super.key});

  @override
  ConsumerState<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<CalendarTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  void _showJournalDetails(BuildContext context, JournalModel journal) {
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
              style: const TextStyle(
                fontFamily: 'Serif',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F0E8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${journal.emotionTag} • Enerji: ${journal.energyScore}/10',
                    style: const TextStyle(
                      fontFamily: 'Sans-Serif',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6F4627),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('dd.MM.yyyy').format(journal.date),
                  style: TextStyle(
                    fontFamily: 'Sans-Serif',
                    fontSize: 14,
                    color: const Color(0xFF2C2520).withValues(alpha: 0.6),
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
                child: Text(
                  journal.content,
                  style: const TextStyle(
                    fontFamily: 'Sans-Serif',
                    fontSize: 16,
                    height: 1.6,
                    color: Color(0xFF2C2520),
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
  Widget build(BuildContext context) {
    final journalsAsync = ref.watch(journalsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Takvim',
              style: TextStyle(
                fontFamily: 'Serif',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 16),
            
            // Calendar
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF4F0E8),
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.only(bottom: 16),
              child: journalsAsync.when(
                data: (journals) {
                  return TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    eventLoader: (day) {
                      return journals.where((j) => isSameDay(j.date, day)).toList();
                    },
                    calendarStyle: const CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: Color(0xFF6F4627),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: Color(0xFF2C2520),
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: Color(0xFF6F4627),
                        shape: BoxShape.circle,
                      ),
                    ),
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(color: Color(0xFF6F4627)),
                  ),
                ),
                error: (e, _) => Center(child: Text('Hata: $e')),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Selected Day Journals
            Expanded(
              child: journalsAsync.when(
                data: (journals) {
                  final selectedJournals = journals.where((j) => isSameDay(j.date, _selectedDay)).toList();
                  
                  if (selectedJournals.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_note_rounded, size: 64, color: const Color(0xFF2C2520).withValues(alpha: 0.2)),
                          const SizedBox(height: 16),
                          Text(
                            'Burada henüz bir şey yok',
                            style: TextStyle(
                              fontFamily: 'Serif',
                              fontSize: 18,
                              color: const Color(0xFF2C2520).withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  return ListView.builder(
                    itemCount: selectedJournals.length,
                    itemBuilder: (context, index) {
                      final journal = selectedJournals[index];
                      return InkWell(
                        onTap: () => _showJournalDetails(context, journal),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF6F4627).withValues(alpha: 0.1)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2C2520).withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                journal.title,
                                style: const TextStyle(
                                  fontFamily: 'Serif',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C2520),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.mood_rounded, size: 16, color: const Color(0xFF6F4627).withValues(alpha: 0.8)),
                                  const SizedBox(width: 4),
                                  Text(
                                    journal.emotionTag,
                                    style: TextStyle(
                                      fontFamily: 'Sans-Serif',
                                      fontSize: 12,
                                      color: const Color(0xFF6F4627).withValues(alpha: 0.8),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(Icons.bolt_rounded, size: 16, color: const Color(0xFF6F4627).withValues(alpha: 0.8)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${journal.energyScore}/10',
                                    style: TextStyle(
                                      fontFamily: 'Sans-Serif',
                                      fontSize: 12,
                                      color: const Color(0xFF6F4627).withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6F4627))),
                error: (e, _) => const Center(child: Text('Veriler yüklenirken hata oluştu.')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
