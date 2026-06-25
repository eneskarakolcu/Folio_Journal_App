import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:go_router/go_router.dart';
import '../../core/routing/app_router.dart';

class PinLockPage extends ConsumerStatefulWidget {
  final bool isSettingPin; // true ise yeni PIN belirleme, false ise PIN girme

  const PinLockPage({super.key, this.isSettingPin = false});

  @override
  ConsumerState<PinLockPage> createState() => _PinLockPageState();
}

class _PinLockPageState extends ConsumerState<PinLockPage> {
  String _enteredPin = '';
  final int _pinLength = 4;

  bool _hasError = false;
  final String _firstPin = '';
  
  // Mod kontrolü: widget parametresinden başlar, gerekirse değişir
  late bool _isSettingPin;
  String? _cachedPinHash;
  bool _isLoadingState = true;

  // Brute-force koruması
  int _failedAttempts = 0;
  bool _isLocked = false;
  int _lockoutSeconds = 0;

  // Theme Colors
  final Color _surfaceColor = const Color(0xFFFCF9F4);
  final Color _surfaceLowColor = const Color(0xFFF4F0E8);
  final Color _primaryColor = const Color(0xFF6F4627);
  final Color _textMainColor = const Color(0xFF2C2520);

  @override
  void initState() {
    super.initState();
    _isSettingPin = widget.isSettingPin;
    _checkExistingPin();
  }

  /// Kayıtlı PIN olup olmadığını kontrol eder.
  /// PIN yoksa ve doğrulama modundaysa, otomatik olarak PIN belirleme moduna geçer.
  Future<void> _checkExistingPin() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // Firebase'in hazır olmasını bir an bekleyelim
      user = await FirebaseAuth.instance.authStateChanges().first;
      if (user == null) {
        if (mounted) setState(() => _isLoadingState = false);
        return;
      }
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data();
      _cachedPinHash = data?['pinHash'] as String?;
      
      if (_cachedPinHash == null && !_isSettingPin) {
        if (mounted) {
          setState(() {
            _isSettingPin = true;
          });
        }
      }
    } catch (e) {
      // Hata durumunda fail-safe
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingState = false;
        });
      }
    }
  }

  void _onKeyPressed(String value) {
    if (_isLocked) return; // Kilitliyken giriş yapılamaz
    
    if (_enteredPin.length < _pinLength) {
      setState(() {
        _enteredPin += value;
        _hasError = false;
      });

      if (_enteredPin.length == _pinLength) {
        _processPin();
      }
    }
  }

  void _onDeletePressed() {
    if (_isLocked) return;
    
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _hasError = false;
      });
    }
  }

  /// Brute-force kilitlemesini başlatır
  void _startLockout() {
    const lockDurationSeconds = 30;
    setState(() {
      _isLocked = true;
      _lockoutSeconds = lockDurationSeconds;
    });

    // BUG-05 FIX: Tüm setState çağrıları mounted kontrolü içinde
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      
      setState(() {
        _lockoutSeconds--;
      });
      
      if (_lockoutSeconds <= 0) {
        if (mounted) {
          setState(() {
            _isLocked = false;
            _failedAttempts = 0;
          });
        }
        return false;
      }
      return true;
    });
  }

  Future<void> _processPin() async {
    // Biraz bekletme hissi vermek için
    await Future.delayed(const Duration(milliseconds: 300));

    if (_isSettingPin) {
      await _handlePinSetting();
    } else {
      await _handlePinVerification();
    }
  }

  /// PIN belirleme akışı (Artık tek seferde PIN oluşturuyor)
  Future<void> _handlePinSetting() async {
    final bytes = utf8.encode(_enteredPin);
    final digest = sha256.convert(bytes);

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'pinHash': digest.toString(),
      }, SetOptions(merge: true));
    }

    if (mounted) {
      _cachedPinHash = digest.toString();
      // PIN doğrulandı olarak işaretle
      ref.read(pinVerifiedProvider.notifier).state = true;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PIN başarıyla oluşturuldu!'),
          backgroundColor: Color(0xFF6F4627),
          behavior: SnackBarBehavior.floating,
        ),
      );

      context.go('/home');
    }
  }

  /// PIN doğrulama akışı
  Future<void> _handlePinVerification() async {
    // Savunma: Eğer hâlâ null ise (olmaz ama) → belirleme moduna geç
    if (_cachedPinHash == null) {
      if (mounted) {
        setState(() {
          _isSettingPin = true;
          _enteredPin = '';
        });
      }
      return;
    }

    final bytes = utf8.encode(_enteredPin);
    final digest = sha256.convert(bytes);

    if (_cachedPinHash == digest.toString()) {
      // ✅ Giriş başarılı — PIN doğrulandı olarak işaretle
      if (mounted) {
        ref.read(pinVerifiedProvider.notifier).state = true;
        context.go('/home');
      }
    } else {
      // ❌ Hatalı PIN
      _failedAttempts++;
      
      setState(() {
        _hasError = true;
        _enteredPin = '';
      });

      // 5 yanlış denemeden sonra kilitle
      if (_failedAttempts >= 5) {
        _startLockout();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String title;
    String subtitle;
    
    if (_isLocked) {
      title = 'Çok Fazla Deneme';
      subtitle = '$_lockoutSeconds saniye bekleyin...';
    } else if (_isSettingPin) {
      if (_firstPin.isEmpty) {
        title = 'Yeni PIN Belirleyin';
        subtitle = 'Lütfen 4 haneli PIN kodunuzu girin';
      } else {
        title = 'PIN Numarasını Onaylayın';
        subtitle = 'Aynı PIN kodunu tekrar girin';
      }
    } else {
      title = 'Günlüğünüze Giriş Yapın';
      subtitle = 'Lütfen 4 haneli PIN kodunuzu girin';
    }

    return Scaffold(
      backgroundColor: _surfaceColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Icon(
              _isLocked ? Icons.lock_clock_rounded : Icons.lock_outline_rounded,
              size: 64,
              color: _isLocked ? Colors.red : _primaryColor,
            ),
            SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _isLocked ? Colors.red : _textMainColor,
                
              ),
            ),
            SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: _textMainColor.withValues(alpha: 0.6),
                
              ),
            ),
            SizedBox(height: 48),

            // PIN Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pinLength, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _enteredPin.length
                        ? _primaryColor
                        : (_hasError ? Colors.red.withValues(alpha: 0.5) : _surfaceLowColor),
                    border: Border.all(
                      color: _hasError ? Colors.red : _primaryColor,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),

            SizedBox(height: 16),
            if (_hasError && !_isSettingPin && !_isLocked)
              Text(
                'Hatalı PIN. Kalan deneme: ${5 - _failedAttempts}',
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              )
            else
              SizedBox(height: 20), // Yer tutucu

            const Spacer(),

            // Numpad
            if (_isLoadingState)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF6F4627)),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                child: IgnorePointer(
                  ignoring: _isLocked,
                  child: Opacity(
                    opacity: _isLocked ? 0.3 : 1.0,
                    child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.2,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      if (index == 9) {
                        return const SizedBox.shrink(); // Boş alan
                      } else if (index == 10) {
                        return _buildNumPadButton('0');
                      } else if (index == 11) {
                        return IconButton(
                          onPressed: _onDeletePressed,
                          icon: Icon(Icons.backspace_outlined, color: _primaryColor),
                          iconSize: 32,
                        );
                      } else {
                        return _buildNumPadButton('${index + 1}');
                      }
                    },
                  ),
                ),
              ),
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildNumPadButton(String number) {
    return InkWell(
      onTap: () => _onKeyPressed(number),
      customBorder: const CircleBorder(),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _surfaceLowColor,
        ),
        child: Center(
          child: Text(
            number,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: _textMainColor,
              
            ),
          ),
        ),
      ),
    );
  }
}
