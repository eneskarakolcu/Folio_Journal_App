# Folio - Akıllı Günlük Uygulaması

**Folio**, kullanıcıların günlük hislerini ve düşüncelerini güvenle kaydedebileceği, görevlerini yönetebileceği ve Gemini yapay zeka entegrasyonu sayesinde duygusal analiz ve kişisel geri bildirimler alabileceği modern bir mobil uygulamadır. Üniversite bitirme projesi kapsamında geliştirilmiştir.

![Folio Cover](https://via.placeholder.com/1200x400.png?text=Folio+-+AI+Powered+Journal)

---

## 🌟 Öne Çıkan Özellikler

*   **🔒 İleri Düzey Güvenlik (PIN Lock):** Kullanıcı verilerini korumak için SHA-256 şifreleme ve Brute-Force korumalı yerel PIN kilidi mekanizması.
*   **🤖 Gemini AI Asistanı:** Günlük girişlerinizi okuyarak duygu durumu analizi yapan ve edebi bir mentör gibi sizinle sohbet eden akıllı asistan.
*   **📊 Haftalık Analiz:** Son 7 günün günlüklerini tarayarak ruh halinize dair empati dolu, özet analiz ve tavsiyeler.
*   **📅 Görev Yöneticisi:** Gündelik görevlerinizi oluşturup, günlük planlarınızı yönetebileceğiniz Firebase destekli To-Do listesi.
*   **☁️ Firebase Bulut Senkronizasyonu:** Tüm günlükler, görevler ve profiller güvenli bir şekilde Firestore'da tutulur. Hesabınızla herhangi bir cihazdan verilerinize ulaşabilirsiniz.
*   **🎨 Dinamik UX/UI:** "IndexedStack" optimizasyonlarıyla akıcı çalışan, Riverpod ile tepkisel hale getirilmiş estetik bir kullanıcı arayüzü.

---

## 🛠 Kullanılan Teknolojiler ve Mimari

Bu proje, modern yazılım prensiplerine uygun olarak temiz mimari (Clean Architecture) yaklaşımlarıyla geliştirilmiştir.

| Kategori | Teknoloji / Paket | Açıklama |
| :--- | :--- | :--- |
| **SDK** | [Flutter](https://flutter.dev/) | Cross-platform mobil uygulama geliştirme |
| **Dil** | [Dart](https://dart.dev/) | Flutter'ın temel programlama dili |
| **State Management**| [Riverpod](https://riverpod.dev/) | Modern, reaktif ve güvenli durum yönetimi |
| **Routing** | [GoRouter](https://pub.dev/packages/go_router) | Declarative yönlendirme ve güvenlik korumalı rotalar |
| **Backend & Auth** | [Firebase](https://firebase.google.com/) | Kimlik doğrulama ve gerçek zamanlı NoSQL veritabanı (Firestore) |
| **AI Integration** | [Google Generative AI](https://pub.dev/packages/google_generative_ai) | Gemini 2.5 Flash model entegrasyonu |
| **Security** | [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage) | Kriptografik PIN yönetimi ve şifreleme (SHA-256) |

---

## 📂 Proje Dizin Yapısı (Feature-First)

Uygulama, kodun sürdürülebilirliğini sağlamak adına **Feature-First (Özellik Odaklı)** bir dizin yapısıyla modüllere ayrılmıştır:

```text
lib/
├── core/                   # Tüm uygulama için ortak dosyalar (Router, tema)
│   └── routing/            # app_router.dart (Auth ve PIN Guard)
├── features/               # Uygulama özellikleri
│   ├── ai_assistant/       # Gemini Service ve Asistan Sohbeti
│   ├── auth/               # Login, Register, Firebase Auth controller
│   ├── home/               # Dashboard ve Bottom Navigation
│   ├── journal/            # Günlük ekleme, takvim görünümü, analizler
│   ├── profile/            # Ayarlar, PIN değiştirme, Çıkış
│   ├── security/           # Pin Lock Page ve kilit yönetimi
│   └── tasks/              # Görev (To-Do) yöneticisi
└── main.dart               # Başlangıç noktası
```

---

## 🚀 Kurulum ve Çalıştırma

Projeyi kendi bilgisayarınızda çalıştırmak için aşağıdaki adımları izleyin:

### Ön Koşullar
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (Sürüm 3.x ve üzeri)
*   [Firebase CLI](https://firebase.google.com/docs/cli) (Firebase projelerini yönetmek için)
*   Geçerli bir **Gemini API Anahtarı**

### 1. Repoyu Klonlayın
```bash
git clone https://github.com/KULLANICI_ADI/folio.git
cd folio
```

### 2. Bağımlılıkları Yükleyin
```bash
flutter pub get
```

### 3. Firebase Yapılandırması
Kendi Firebase projenizi oluşturun, Authentication (Email/Password) ve Firestore veritabanını etkinleştirin. Daha sonra projeyi Firebase'e bağlayın:
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
*(Bu komut `lib/firebase_options.dart` dosyasını projenize ekleyecektir.)*

### 4. Gemini API Anahtarını Ayarlayın
Gemini API hizmetlerini kullanabilmek için `lib/features/ai_assistant/gemini_service.dart` dosyasında bulunan `defaultValue` kısmına API anahtarınızı yerleştirin veya `--dart-define` kullanarak build anında tanımlayın.

### 5. Uygulamayı Çalıştırın
```bash
flutter run
```

---

## 🔐 Güvenlik Mekanizmaları

Folio, yetkisiz erişimleri engellemek için üç katmanlı bir güvenlik yapısı kullanır:
1.  **Firebase Auth Guard:** Kullanıcının Firebase üzerinde oturum açıp açmadığını router seviyesinde denetler. Oturumu olmayanlar sadece `/login` ve `/register` rotalarına erişebilir.
2.  **Local PIN Guard:** Oturum açmış olsa bile `pinVerifiedProvider` kontrolünden geçmeyen hiçbir kullanıcı korumalı verilere (günlük, görevler) erişemez.
3.  **Brute-Force Protection:** PIN ekranında 5 hatalı deneme yapıldığında, uygulama güvenliği artırmak için sistem 30 saniye boyunca kendini kilitler.

---

## 👨‍💻 Geliştirici

Bu proje, modern uygulama mimarisi, bulut tabanlı sistemler ve yapay zeka entegrasyonu dersleri kapsamında geliştirilmiş akademik bir çalışmadır.
