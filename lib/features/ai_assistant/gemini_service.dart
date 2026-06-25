import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) {
  // Lütfen buraya kendi Gemini API anahtarınızı ekleyin veya ortam değişkeninden alın
  // API anahtarı build-time'da enjekte edilir: flutter run --dart-define=GEMINI_API_KEY=ANAHTARINIZ
  const apiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  return GeminiService(apiKey: apiKey);
});

class GeminiService {
  final String apiKey;
  late final GenerativeModel _analyzerModel;
  late final GenerativeModel _chatModel;

  GeminiService({required this.apiKey}) {
    // JSON çıktı üreten analiz modeli (günlük analizi için)
    _analyzerModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
      ),
      systemInstruction: Content.system('''
Sen profesyonel bir günlük analiz asistanısın. Kullanıcının girdiği günlük metnini analiz ederek aşağıda belirtilen JSON formatında çıktı vermelisin. Çıktı KESİNLİKLE geçerli bir JSON olmalıdır.
Format:
{
  "title": "Günlük metni için anlamlı ve yaratıcı bir başlık (Maksimum 5 kelime)",
  "emotion_tag": "Metindeki ana duygu durumu (Örn: Mutlu, Stresli, Huzurlu, Odaklanmış, Yorgun)",
  "energy_score": 1 ile 10 arasında enerji seviyesi puanı (Sayısal tam sayı değer)
}
'''),
    );

    // Düz metin çıktı üreten sohbet/analiz modeli (haftalık analiz ve asistan sohbeti için)
    _chatModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
    );
  }

  /// API key'in geçerli olup olmadığını kontrol eder
  bool get isApiKeyConfigured => apiKey.isNotEmpty;

  /// Günlük metnini analiz edip JSON verisi olarak döner
  Future<Map<String, dynamic>> analyzeJournal(String content) async {
    if (!isApiKeyConfigured) {
      throw Exception('Gemini API anahtarı yapılandırılmamış.');
    }

    if (content.trim().isEmpty) {
      throw Exception('Analiz edilecek içerik boş.');
    }

    try {
      final response = await _analyzerModel.generateContent(
        [Content.text(content)],
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Yapay zeka yanıt süre aşımına uğradı.');
        },
      );

      final text = response.text;
      if (text != null && text.isNotEmpty) {
        final Map<String, dynamic> data = jsonDecode(text);
        return data;
      }
      throw Exception('Gemini boş yanıt döndürdü.');
    } on FormatException {
      throw Exception('Yapay zeka yanıtı geçersiz JSON formatında.');
    } catch (e) {
      throw Exception('Günlük analizi sırasında hata oluştu: $e');
    }
  }

  /// Geçmiş günlüklerden yola çıkarak asistan sohbeti başlatır
  ChatSession startAssistantChat(List<String> recentJournalsSummary) {
    String contextPrompt = '';
    if (recentJournalsSummary.isNotEmpty) {
      contextPrompt = 'Kullanıcının son 7 gündeki günlük girişlerinin özetleri şunlardır:\n';
      for (int i = 0; i < recentJournalsSummary.length; i++) {
        contextPrompt += '- ${recentJournalsSummary[i]}\n';
      }
      contextPrompt += '\nBu geçmişi göz önünde bulundurarak kullanıcıya destek ol, empati kur ve tavsiyeler ver. Kullanıcıya "Günlük" kelimesi dışında (örneğin günce) kelimeler KESİNLİKLE kullanma.';
    } else {
      contextPrompt = 'Sen kullanıcının kişisel asistanısın. Kullanıcıya destek ol, empati kur ve yardımcı ol. Konuşmalarında sadece "Günlük" kelimesini kullan.';
    }

    final customizedChatModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      systemInstruction: Content.system(contextPrompt),
    );

    return customizedChatModel.startChat();
  }

  /// Kullanıcının son 7 gündeki günlüklerini alarak mentorlük tadında haftalık ruh hali analizi sunar
  Future<String> getWeeklyAnalysis(List<String> journals) async {
    if (journals.isEmpty) {
      return "Geçtiğimiz hafta henüz günlük yazmadın. Kendini daha iyi anlamak için düşüncelerini kaydetmeye başlayabilirsin.";
    }

    if (!isApiKeyConfigured) {
      return "Yapay zeka bağlantısı yapılandırılmamış. Lütfen API anahtarını ayarlayın.";
    }

    String prompt = "Aşağıda kullanıcının son 7 gününe ait günlük kayıtları var. Bu kayıtlara dayanarak ona empati dolu, edebi ve sanki bilge bir mentör edasıyla haftalık ruh hali özeti ve tavsiye ver. En fazla 3-4 paragraf olsun ve 'Günce' kelimesini KESİNLİKLE kullanma, sadece 'Günlük' kelimesini kullan:\n\n";
    for (int i = 0; i < journals.length; i++) {
      prompt += "- ${journals[i]}\n";
    }

    try {
      // _chatModel kullanılıyor (JSON zorlaması yok — düz metin döner)
      final response = await _chatModel.generateContent(
        [Content.text(prompt)],
      ).timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw Exception('Zaman aşımı');
        },
      );
      return response.text ?? "Analiz oluşturulamadı.";
    } catch (e) {
      return "Yapay zeka analizi şu an kullanılamıyor. Lütfen daha sonra tekrar dene.";
    }
  }
}
