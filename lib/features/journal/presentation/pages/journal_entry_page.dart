import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../controllers/journal_controller.dart';

class JournalEntryPage extends ConsumerStatefulWidget {
  const JournalEntryPage({super.key});

  @override
  ConsumerState<JournalEntryPage> createState() => _JournalEntryPageState();
}

class _JournalEntryPageState extends ConsumerState<JournalEntryPage> {
  final _contentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Sayfa açıldığında klavyeyi otomatik aç
    Future.delayed(const Duration(milliseconds: 100), () {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _contentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _saveJournal() {
    final content = _contentController.text.trim();
    if (content.isEmpty) return;
    
    // Klavyeyi kapat
    _focusNode.unfocus();
    
    // BUG-04 FIX: Doğrudan saveJournal çağır, sonucu ref.listen ile dinle
    ref.read(journalControllerProvider.notifier).saveJournal(content, selectedDate: _selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final journalState = ref.watch(journalControllerProvider);
    final isLoading = journalState.isLoading;

    // BUG-04 FIX: Kayıt sonucunu ref.listen ile dinle
    ref.listen<AsyncValue<void>>(journalControllerProvider, (previous, next) {
      // Sadece loading → data geçişinde başarı mesajı göster
      if (previous?.isLoading == true) {
        next.whenOrNull(
          data: (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Günlüğünüz başarıyla kaydedildi!'),
                  backgroundColor: Color(0xFF6F4627),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              context.pop();
            }
          },
        );
      }
      next.whenOrNull(
        error: (error, _) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(error.toString()),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      );
    });

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text('Günlük Yaz'),
            leading: IconButton(
              icon: Icon(Icons.close_rounded),
              onPressed: () => context.pop(),
            ),
            actions: [
              TextButton.icon(
                onPressed: isLoading ? null : _saveJournal,
                icon: Icon(Icons.check_circle_outline, color: Color(0xFF6F4627)),
                label: Text(
                  'Mühürle ve Kaydet',
                  style: TextStyle(
                    color: Color(0xFF6F4627),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(width: 8),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Row(
                  children: [
                    ActionChip(
                      avatar: Icon(Icons.calendar_month_rounded, size: 18, color: Color(0xFF6F4627)),
                      label: Text(
                        '${_selectedDate.day.toString().padLeft(2, '0')}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.year}',
                        style: const TextStyle(
                          color: Color(0xFF6F4627),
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
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF6F4627),
                                  onPrimary: Colors.white,
                                  onSurface: Color(0xFF2C2520),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null && picked != _selectedDate) {
                          setState(() {
                            _selectedDate = picked;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: TextField(
                    controller: _contentController,
                    focusNode: _focusNode,
                    maxLines: null,
                    expands: true,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      height: 1.6,
                      color: Color(0xFF2C2520),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Bugün (veya o gün) zihninden neler geçti?...',
                      hintStyle: TextStyle(
                        color: const Color(0xFF2C2520).withValues(alpha: 0.4),
                        fontStyle: FontStyle.italic,
                      ),
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Yükleme Animasyonu Overlay
        if (isLoading)
          Container(
            color: const Color(0xFFFCF9F4).withValues(alpha: 0.9),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFF6F4627),
                      strokeWidth: 3,
                    ),
                    SizedBox(height: 32),
                    Text(
                      'Yapay zeka günlüğünü analiz ediyor...',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C2520),
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Duygular fısıldanıyor, kelimeler mühürleniyor.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: const Color(0xFF2C2520).withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
