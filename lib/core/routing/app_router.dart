import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/security/pin_lock_page.dart';
import '../../features/home/presentation/pages/dashboard_page.dart';
import '../../features/journal/presentation/pages/journal_entry_page.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// PIN doğrulanmış mı takip eden provider.
/// Uygulama başladığında false'dur. PIN ekranı başarıyla geçildikten sonra true olur.
/// Kullanıcı çıkış yaptığında (authState null olduğunda) otomatik olarak false'a döner.
final pinVerifiedProvider = StateProvider<bool>((ref) {
  // Auth state'i dinle — kullanıcı çıkış yaparsa PIN doğrulamasını sıfırla
  ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
    if (next.value == null) {
      ref.controller.state = false;
    }
  });
  return false;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final isPinVerified = ref.watch(pinVerifiedProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoading = authState.isLoading;
      if (isLoading) return null;

      final isAuth = authState.value != null;
      final currentPath = state.uri.path;

      // Giriş gerektirmeyen sayfalar
      final publicPaths = ['/login', '/register'];
      final isOnPublicPage = publicPaths.contains(currentPath);

      // Kullanıcı giriş yapmamışsa ve public sayfalarda değilse → login'e gönder
      if (!isAuth && !isOnPublicPage) {
        return '/login';
      }

      // Kullanıcı giriş yapmışsa ve public sayfadaysa → PIN sayfasına gönder
      if (isAuth && isOnPublicPage) {
        return '/pin_lock';
      }

      // Kullanıcı giriş yapmış ama PIN doğrulanmamışsa ve PIN sayfasında değilse
      if (isAuth && !isPinVerified && currentPath != '/pin_lock') {
        return '/pin_lock';
      }

      // PIN doğrulandıysa ve hala pin sayfasındaysa -> home'a yönlendir
      if (isAuth && isPinVerified && currentPath == '/pin_lock') {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/pin_lock',
        builder: (context, state) {
          // Eğer ekstra parametre olarak isSettingPin geldiyse onu kullan
          final isSettingPin = state.extra as bool? ?? false;
          return PinLockPage(isSettingPin: isSettingPin);
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: '/journal_entry',
        builder: (context, state) => const JournalEntryPage(),
      ),
    ],
  );
});
