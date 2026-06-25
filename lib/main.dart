import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/routing/app_router.dart';
import 'core/providers/locale_provider.dart';
import 'firebase_options.dart';

/// Firebase kurulumunun başarılı olup olmadığını takip eden provider
final firebaseInitializationProvider = FutureProvider<bool>((ref) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
    return false;
  }
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseInitState = ref.watch(firebaseInitializationProvider);

    // Firebase durumuna göre doğru MaterialApp varyantını döndür.
    // BUG-03 FIX: Artık çift MaterialApp yok — Firebase başarılıysa
    // doğrudan MaterialApp.router kullanılıyor.
    return firebaseInitState.when(
      data: (isInitialized) {
        if (isInitialized) {
          // Firebase başarılıysa → GoRouter ile tam uygulama
          final router = ref.watch(appRouterProvider);
          return MaterialApp.router(
            title: 'Folio',
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(),
            routerConfig: router,
          );
        } else {
          // Firebase başarısız → Hata ekranı
          return MaterialApp(
            title: 'Folio',
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(),
            home: const FirebaseErrorScreen(),
          );
        }
      },
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: Color(0xFF6F4627)),
          ),
        ),
      ),
      error: (e, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: FirebaseErrorScreen(errorText: e.toString()),
      ),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      scaffoldBackgroundColor: const Color(0xFFFCF9F4),
      primaryColor: const Color(0xFF6F4627),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6F4627),
        surface: const Color(0xFFFCF9F4),
        primary: const Color(0xFF6F4627),
        onSurface: const Color(0xFF2C2520),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Serif', color: Color(0xFF2C2520)),
        titleLarge: TextStyle(fontFamily: 'Serif', color: Color(0xFF2C2520)),
        bodyLarge: TextStyle(fontFamily: 'Sans-Serif', color: Color(0xFF2C2520)),
        bodyMedium: TextStyle(fontFamily: 'Sans-Serif', color: Color(0xFF2C2520)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFCF9F4),
        foregroundColor: Color(0xFF2C2520),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Serif',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2C2520),
        ),
        iconTheme: IconThemeData(color: Color(0xFF2C2520)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6F4627),
          foregroundColor: const Color(0xFFFCF9F4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontFamily: 'Sans-Serif',
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF4F0E8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6F4627), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF2C2520)),
        hintStyle: const TextStyle(color: Color(0xFF2C2520)),
        prefixIconColor: const Color(0xFF6F4627),
      ),
    );
  }
}

/// Firebase bağlantısı kurulamadığında çıkan bilgilendirme ekranı
class FirebaseErrorScreen extends StatelessWidget {
  final String? errorText;
  const FirebaseErrorScreen({super.key, this.errorText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9F4),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              const Text(
                'Veritabanı Bağlantısı Eksik',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Serif',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C2520),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Uygulamanın çalışabilmesi için Firebase veritabanına bağlanması gerekiyor.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withAlpha(50)),
                ),
                child: const Column(
                  children: [
                    Text(
                      'ÇÖZÜM:',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Terminali açıp şu komutu yazın ve projeyi yeniden başlatın:',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14),
                    ),
                    SizedBox(height: 12),
                    SelectableText(
                      'flutterfire configure',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Color(0xFF6F4627),
                      ),
                    ),
                  ],
                ),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 16),
                Text(
                  errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
