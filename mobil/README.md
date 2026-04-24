# DocuMind Mobile

DocuMind mobil istemcisi (Android + iOS). Mevcut ASP.NET Core 9 backend'e
bağlanır; PDF/DOCX yükleme, AI özet/keyword görüntüleme ve semantic arama
sunar.

## Teknoloji

- Flutter 3.24+ / Dart 3.5+
- State yönetimi: `provider`
- Navigasyon: `go_router`
- HTTP: `dio` (interceptor ile JWT enjeksiyonu ve 401 logout)
- Token saklama: `shared_preferences`
- Dosya seçimi: `file_picker`
- Konfigürasyon: `flutter_dotenv`
- Tarih formatı: `intl` (Türkçe locale)

Arayüz dili Türkçe; kod, dosya adları ve yorumlar İngilizce.

## Klasör Yapısı

```
mobil/
├── .env                 # backend URL (asset olarak yüklenir)
├── pubspec.yaml
└── lib/
    ├── main.dart
    ├── core/
    │   ├── constants/   # api_constants, app_constants
    │   ├── theme/       # app_colors, app_theme (M3 light + dark)
    │   ├── utils/       # token_manager, helpers (status, file icon, format)
    │   ├── network/     # dio_client + auth_interceptor (Bearer + 401)
    │   └── widgets/     # keyword_badge, status_badge, custom_button
    ├── models/          # user, document, document_search_result, api_response
    ├── services/        # auth_service, document_service
    ├── providers/       # auth, document, theme
    ├── screens/
    │   ├── splash/
    │   ├── auth/        # login + register
    │   ├── dashboard/
    │   └── document/    # detail (status polling)
    └── router/          # go_router config + route guards
```

## Backend ile Uyum

Backend gerçek davranışları mobil tarafında karşılanmıştır:

| Konu | Detay |
| ---- | ----- |
| Port | `http://localhost:5278` (HTTP launch profile, `backend/Properties/launchSettings.json`). |
| Android emülatör | Host loopback `10.0.2.2` üzerinden `http://10.0.2.2:5278`. |
| HTTPS yönlendirme | `Program.cs` artık yalnızca **Development dışında** `UseHttpsRedirection()` çalıştırır; emülatörden plain HTTP destekli. |
| Enum serileştirme | `/api/documents` ve `/api/documents/{id}` `fileType`/`status` alanlarını **int** döner; `/api/documents/search` ise **string** döner. `Document.fromJson` ve `DocumentSearchResult.fromJson` her iki şekli kabul eder. |
| Search min uzunluk | Backend 2 karakterden kısa sorgular için 400 döner; `DocumentProvider.searchDocuments` istek atmadan önce 2 karakter eşiğini uygular. |
| Upload alanı | `multipart/form-data` içinde alan adı `file` (backend `[FromForm] IFormFile file`). |
| AuthResponse | `{ token, user: { id, email, fullName, createdAt } }` — `AuthService` bu şekli parse eder. |
| 401 davranışı | `AuthInterceptor` token'ı siler, `AuthProvider.handleUnauthorized()` tetikler, router `/login`'e yönlendirir. |

## Konfigürasyon (.env)

Asset olarak `pubspec.yaml`'da bildirilmiştir:

```env
# Android emulator -> 10.0.2.2 (host loopback)
API_BASE_URL=http://10.0.2.2:5278
```

Diğer hedefler için:

| Hedef | API_BASE_URL |
| ----- | ------------ |
| Android emülatör | `http://10.0.2.2:5278` |
| Android fiziksel cihaz | `http://<bilgisayarınızın-LAN-IP'si>:5278` (örn. `http://192.168.1.42:5278`) |
| iOS simulator | `http://localhost:5278` |
| iOS fiziksel cihaz | `http://<bilgisayarınızın-LAN-IP'si>:5278` |

## Kurulum

```bash
cd mobil
flutter pub get
```

Backend'i ayrı terminalde başlatın:

```bash
cd backend
dotnet run
# http://localhost:5278 üzerinde Kestrel ayağa kalkar (Development profili)
```

AI servisini (FastAPI) çalışır halde tutun (özet/keyword/embedding için):

```bash
cd ai-service
python main.py   # http://localhost:8000
```

## Çalıştırma

Cihaz/emülatörü listeleyin:

```bash
flutter devices
```

Çalıştırma:

```bash
# Android emülatör
flutter run -d emulator-5554

# iOS simulator
flutter run -d "iPhone 15"
```

## Geliştirici Notları

- Cleartext HTTP geliştirme amaçlıdır:
  - Android: `android:usesCleartextTraffic="true"` (`AndroidManifest.xml`).
  - iOS: `NSAllowsArbitraryLoads = true` (`Info.plist`).
  Üretim build'lerinde HTTPS kullanılmalı ve bu bayraklar kaldırılmalıdır.
- Tema tercihi `SharedPreferences` `theme_mode` anahtarında saklanır;
  varsayılan `system`. Dashboard sağ üstteki ikon dark/light arasında geçer
  ve seçim cihazda kalıcıdır.
- `Document Detail` ekranı, status `Processing` (1) iken her 3 saniyede bir
  `GET /api/documents/{id}` çağırır; status değişince timer otomatik durur.
- Tüm Dio hataları `helpers.dioErrorToMessage` üzerinden Türkçe snackbar
  mesajına çevrilir.

## Sorun Giderme

- **`Connection refused 10.0.2.2:5278`**: Backend `http` profilinde değil
  ya da `dotnet run` başlatılmadı. `cd backend && dotnet run --launch-profile http`.
- **`Cleartext HTTP traffic not permitted` (Android fiziksel cihaz)**: `release`
  build'de cleartext kapalıdır. Geliştirme için `network_security_config.xml`
  ekleyip ilgili host'a izin verin veya HTTPS kullanın.
- **iOS simulator HTTP'yi reddediyor**: `Info.plist` içindeki
  `NSAppTransportSecurity` bloğunun mevcut olduğundan emin olun, sonra
  Pod'ları yeniden çekin (`cd ios && pod install`).
