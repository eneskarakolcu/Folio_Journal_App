import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../gemini_service.dart';
import '../../../journal/presentation/pages/calendar_tab.dart';

final chatSessionProvider = FutureProvider.autoDispose<ChatSession>((ref) async {
  final geminiService = ref.read(geminiServiceProvider);
  
  if (!geminiService.isApiKeyConfigured) {
    throw Exception('Gemini API anahtarı yapılandırılmamış.');
  }
  
  final journals = await ref.read(journalsProvider.future);

  // Son 7 günün özetini alalım
  final recentJournals = journals
      .where((j) => j.date.isAfter(DateTime.now().subtract(const Duration(days: 7))))
      .take(7)
      .map((j) => "${j.date.toIso8601String().substring(0, 10)}: ${j.emotionTag} - ${j.title}")
      .toList();

  return geminiService.startAssistantChat(recentJournals);
});

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}

class AssistantTab extends ConsumerStatefulWidget {
  const AssistantTab({super.key});

  @override
  ConsumerState<AssistantTab> createState() => _AssistantTabState();
}

class _AssistantTabState extends ConsumerState<AssistantTab> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _hasAddedWelcomeMessage = false; // Sonsuz rebuild'i önleyen flag

  /// Maksimum mesaj uzunluğu
  static const int _maxMessageLength = 2000;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(ChatSession chatSession) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // Mesaj uzunluk kontrolü
    if (text.length > _maxMessageLength) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mesaj çok uzun. Maksimum 2000 karakter.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isTyping = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      final response = await chatSession.sendMessage(Content.text(text));
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(text: response.text ?? 'Üzgünüm, cevap üretemedim.', isUser: false));
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(text: 'Bir hata oluştu. Lütfen daha sonra tekrar dene.', isUser: false));
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatSessionAsync = ref.watch(chatSessionProvider);

    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Akıllı Asistan',
                style: TextStyle(
                  fontFamily: 'Serif',
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C2520),
                ),
              ),
            ),
          ),

          Expanded(
            child: chatSessionAsync.when(
              data: (chatSession) {
                // Başlangıç mesajını sadece bir kez ekle — sonsuz rebuild'i önler
                if (!_hasAddedWelcomeMessage) {
                  _hasAddedWelcomeMessage = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _messages.add(ChatMessage(
                          text: 'Merhaba! Sana nasıl yardımcı olabilirim? Son günlerdeki hislerin hakkında konuşmak ister misin?',
                          isUser: false,
                        ));
                      });
                    }
                  });
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _messages.length + (_isTyping ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _messages.length && _isTyping) {
                            return _buildTypingIndicator();
                          }

                          final message = _messages[index];
                          return _buildMessageBubble(message);
                        },
                      ),
                    ),

                    // Input Area
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF9F4),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2C2520).withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F0E8),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: TextField(
                                  controller: _messageController,
                                  maxLength: _maxMessageLength,
                                  maxLines: null,
                                  decoration: const InputDecoration(
                                    hintText: 'Bir mesaj yaz...',
                                    border: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    fillColor: Colors.transparent,
                                    counterText: '', // Karakter sayacını gizle
                                  ),
                                  onSubmitted: (_) => _sendMessage(chatSession),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _isTyping ? null : () => _sendMessage(chatSession),
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _isTyping
                                      ? const Color(0xFF6F4627).withValues(alpha: 0.5)
                                      : const Color(0xFF6F4627),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.send_rounded, color: Color(0xFFFCF9F4), size: 24),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF6F4627)),
                    SizedBox(height: 16),
                    Text('Asistan hazırlanıyor...', style: TextStyle(fontFamily: 'Serif')),
                  ],
                ),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 48, color: Colors.orange),
                      const SizedBox(height: 16),
                      Text(
                        'Asistan başlatılamadı:\n$e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: 'Serif', color: Color(0xFF2C2520)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: message.isUser ? const Color(0xFF6F4627) : const Color(0xFFF4F0E8),
          borderRadius: BorderRadius.circular(20).copyWith(
            bottomRight: message.isUser ? const Radius.circular(4) : const Radius.circular(20),
            bottomLeft: !message.isUser ? const Radius.circular(4) : const Radius.circular(20),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            fontFamily: 'Sans-Serif',
            fontSize: 15,
            height: 1.4,
            color: message.isUser ? const Color(0xFFFCF9F4) : const Color(0xFF2C2520),
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F0E8),
          borderRadius: BorderRadius.circular(20).copyWith(
            bottomLeft: const Radius.circular(4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDot(0),
            const SizedBox(width: 4),
            _buildDot(1),
            const SizedBox(width: 4),
            _buildDot(2),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutSine,
      builder: (context, value, child) {
        return Opacity(
          opacity: (value + (index * 0.3)) % 1.0,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF2C2520).withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
