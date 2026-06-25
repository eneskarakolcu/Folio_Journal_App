import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
  return AuthController();
});

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController() : super(const AsyncData(null));

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Kayıt işlemi tamamlandığında true döner (register_page'de yarış durumunu önlemek için)
  bool _hasSuccessfulRegistration = false;
  bool get hasSuccessfulRegistration => _hasSuccessfulRegistration;

  Future<void> login(String email, String password) async {
    // Input validation
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();
    
    if (trimmedEmail.isEmpty || trimmedPassword.isEmpty) {
      state = AsyncError('E-posta ve şifre boş bırakılamaz.', StackTrace.current);
      return;
    }

    state = const AsyncLoading();
    try {
      await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: trimmedPassword,
      );
      state = const AsyncData(null);
    } on FirebaseAuthException catch (e) {
      state = AsyncError(
        _getReadableAuthError(e.code),
        StackTrace.current,
      );
    } catch (e) {
      state = AsyncError('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.', StackTrace.current);
    }
  }

  Future<void> register(String name, String surname, String email, String password) async {
    // Input validation
    final trimmedName = name.trim();
    final trimmedSurname = surname.trim();
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    if (trimmedName.isEmpty || trimmedSurname.isEmpty || trimmedEmail.isEmpty || trimmedPassword.isEmpty) {
      state = AsyncError('Tüm alanlar doldurulmalıdır.', StackTrace.current);
      return;
    }

    _hasSuccessfulRegistration = false;
    state = const AsyncLoading();
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: trimmedPassword,
      );

      final uid = userCredential.user?.uid;
      if (uid != null) {
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'name': trimmedName,
          'surname': trimmedSurname,
          'createdAt': FieldValue.serverTimestamp(),
          'pinHash': null,
        });
      }
      
      _hasSuccessfulRegistration = true;
      state = const AsyncData(null);
    } on FirebaseAuthException catch (e) {
      state = AsyncError(
        _getReadableAuthError(e.code),
        StackTrace.current,
      );
    } catch (e) {
      state = AsyncError('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.', StackTrace.current);
    }
  }

  /// Firebase hata kodlarını kullanıcı dostu Türkçe mesajlara çevirir
  String _getReadableAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Bu e-posta adresiyle kayıtlı bir hesap bulunamadı.';
      case 'wrong-password':
        return 'Girilen şifre hatalı.';
      case 'invalid-email':
        return 'Geçersiz e-posta adresi formatı.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kullanılıyor.';
      case 'weak-password':
        return 'Şifre çok zayıf. Daha güçlü bir şifre belirleyin.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Lütfen daha sonra tekrar deneyin.';
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      default:
        return 'Bir hata oluştu. Lütfen tekrar deneyin.';
    }
  }
}
