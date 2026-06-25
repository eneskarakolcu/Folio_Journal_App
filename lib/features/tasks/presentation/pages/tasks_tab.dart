import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/task_model.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/providers/locale_provider.dart';


/// Maksimum görev metni uzunluğu
const int _maxTaskLength = 500;

final tasksProvider = StreamProvider<List<TaskModel>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('tasks')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => TaskModel.fromJson(doc.data())).toList();
  });
});

class TasksTab extends ConsumerStatefulWidget {
  const TasksTab({super.key});

  @override
  ConsumerState<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends ConsumerState<TasksTab> {
  final _taskController = TextEditingController();
  bool _isSubmitting = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  Future<void> _addTask() async {
    final text = _taskController.text.trim();
    if (text.isEmpty) return;

    if (text.length > _maxTaskLength) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Görev metni çok uzun. Maksimum 500 karakter.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSubmitting = true);

    try {
      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks')
          .doc();

      final task = TaskModel(
        id: docRef.id,
        taskText: text,
        isCompleted: false,
        date: _selectedDate,
        createdAt: DateTime.now(),
      );

      await docRef.set(task.toJson());
      _taskController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Görev eklenirken bir hata oluştu.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _toggleTask(TaskModel task) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks')
          .doc(task.id)
          .update({'isCompleted': !task.isCompleted});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Görev güncellenirken bir hata oluştu.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _deleteTask(TaskModel task) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks')
          .doc(task.id)
          .delete();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Görev silinirken bir hata oluştu.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final currentLocale = ref.watch(localeProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              translate(currentLocale, 'tasks_title'),
              style: const TextStyle(
                fontFamily: 'Serif',
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2520),
              ),
            ),
            const SizedBox(height: 24),

            // Premium Add Task Section
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFCF9F4),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6F4627).withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
                border: Border.all(color: const Color(0xFF6F4627).withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 8, top: 4, bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _taskController,
                            maxLength: _maxTaskLength,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              color: const Color(0xFF2C2520),
                            ),
                            decoration: InputDecoration(
                              hintText: translate(currentLocale, 'add_new_task'),
                              hintStyle: GoogleFonts.inter(
                                color: const Color(0xFF2C2520).withValues(alpha: 0.4),
                              ),
                              border: InputBorder.none,
                              counterText: '',
                            ),
                            onSubmitted: (_) => _addTask(),
                          ),
                        ),
                        IconButton(
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Color(0xFF6F4627), strokeWidth: 2),
                                )
                              : const Icon(Icons.arrow_upward_rounded, color: Color(0xFFFCF9F4)),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF6F4627),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _isSubmitting ? null : _addTask,
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: const Color(0xFF6F4627).withValues(alpha: 0.1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.calendar_month_rounded, size: 16, color: Color(0xFF6F4627)),
                          label: Text(
                            '${_selectedDate.day.toString().padLeft(2, '0')}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.year}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF6F4627),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor: const Color(0xFFF4F0E8),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime.now().subtract(const Duration(days: 365)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (picked != null) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Task List
            Expanded(
              child: tasksAsync.when(
                data: (tasks) {
                  if (tasks.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome, size: 64, color: const Color(0xFF6F4627).withValues(alpha: 0.2)),
                          const SizedBox(height: 16),
                          Text(
                            translate(currentLocale, 'nothing_here_yet'),
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2C2520).withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final isToday = task.date.day == DateTime.now().day && task.date.month == DateTime.now().month;
                      final dateLabel = isToday 
                        ? (currentLocale == 'tr' ? 'Bugün' : currentLocale == 'en' ? 'Today' : 'Aujourd\'hui')
                        : '${task.date.day.toString().padLeft(2, '0')}.${task.date.month.toString().padLeft(2, '0')}';

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: task.isCompleted ? const Color(0xFFFCF9F4).withValues(alpha: 0.5) : const Color(0xFFFCF9F4),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: task.isCompleted ? [] : [
                            BoxShadow(
                              color: const Color(0xFF6F4627).withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: task.isCompleted 
                              ? const Color(0xFF6F4627).withValues(alpha: 0.1) 
                              : const Color(0xFF6F4627).withValues(alpha: 0.2)
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          leading: GestureDetector(
                            onTap: () => _toggleTask(task),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: task.isCompleted ? const Color(0xFF6F4627) : const Color(0xFF6F4627).withValues(alpha: 0.3),
                                  width: 2,
                                ),
                                color: task.isCompleted ? const Color(0xFF6F4627) : Colors.transparent,
                              ),
                              child: task.isCompleted
                                  ? const Icon(Icons.check, size: 18, color: Color(0xFFFCF9F4))
                                  : null,
                            ),
                          ),
                          title: Text(
                            task.taskText,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: task.isCompleted ? FontWeight.normal : FontWeight.w500,
                              color: task.isCompleted ? const Color(0xFF2C2520).withValues(alpha: 0.4) : const Color(0xFF2C2520),
                              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: task.isCompleted ? Colors.transparent : const Color(0xFFF4F0E8),
                                  borderRadius: BorderRadius.circular(12),
                                  border: task.isCompleted ? Border.all(color: const Color(0xFF6F4627).withValues(alpha: 0.2)) : null,
                                ),
                                child: Text(
                                  dateLabel,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: task.isCompleted ? const Color(0xFF6F4627).withValues(alpha: 0.5) : const Color(0xFF6F4627),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE57373)),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: translate(currentLocale, 'delete'),
                                onPressed: () async {
                                  // Anında lokal silme onayı
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(translate(currentLocale, 'delete')),
                                      content: const Text('Görevi silmek istediğinize emin misiniz?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: Text(translate(currentLocale, 'cancel')),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          child: Text(translate(currentLocale, 'delete'), style: const TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm == true) {
                                    _deleteTask(task);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6F4627))),
                error: (e, _) => const Center(child: Text('Hata oluştu.')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
