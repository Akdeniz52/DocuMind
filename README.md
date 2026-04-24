# DocuMind

DocuMind; PDF/DOCX belgelerini yükleyip AI ile özetleyen, anahtar kelime çıkaran ve semantik olarak aratabilen çok katmanlı bir doküman yönetim uygulamasıdır.

Monorepo içinde 4 ana parça bulunur:

- `backend` -> ASP.NET Core Web API (auth, belge yönetimi, arama, dosya servisleme)
- `ai-service` -> FastAPI servisi (metin çıkarma, OCR fallback, özet/keyword, embedding)
- `frontend` -> Next.js web istemcisi
- `mobil` -> Flutter mobil istemci

## İçindekiler

- [Özellikler](#özellikler)
- [Teknoloji Yığını](#teknoloji-yığını)
- [Mimari](#mimari)
- [Klasör Yapısı](#klasör-yapısı)
- [Çalışma Prensibi (Akış)](#çalışma-prensibi-akış)
- [Kurulum](#kurulum)
- [Ortam Değişkenleri](#ortam-değişkenleri)
- [Çalıştırma](#çalıştırma)
- [API Özeti](#api-özeti)
- [OCR (Taranmış PDF) Notları](#ocr-taranmış-pdf-notları)
- [Sorun Giderme](#sorun-giderme)

## Özellikler

- JWT tabanlı kimlik doğrulama (register, login, Google login)
- Kullanıcı bazlı belge yükleme (`PDF`, `DOCX`) ve saklama
- Arka planda AI işleme kuyruğu benzeri asenkron akış
- Belge özeti + anahtar kelime çıkarımı (Gemini)
- Embedding üretimi ve PostgreSQL + pgvector üzerinde semantik arama
- Karma arama yaklaşımı:
  - isim/başlık literal eşleşmeleri
  - embedding tabanlı semantik benzerlik
  - keyword/title boost ile hibrit skor
- Taranmış PDF'ler için Tesseract OCR fallback desteği

## Teknoloji Yığını

### Backend (`backend`)

- .NET 9 / ASP.NET Core Web API
- Entity Framework Core 9
- PostgreSQL + `pgvector`
- JWT Bearer Authentication
- Swagger / OpenAPI

### AI Service (`ai-service`)

- Python + FastAPI
- PyMuPDF (`pymupdf`) ile PDF metin çıkarma
- `python-docx` ile DOCX metin çıkarma
- Google Gemini (`google-genai`) ile analiz
- `sentence-transformers` ile embedding
- Tesseract OCR (`pytesseract` + `Pillow`) fallback

### Frontend (`frontend`)

- Next.js 14 (App Router) + React 18 + TypeScript
- Tailwind CSS + UI bileşenleri
- Axios ile API iletişimi (`NEXT_PUBLIC_API_URL`)

### Mobile (`mobil`)

- Flutter 3.24+ / Dart 3.5+
- Dio, Provider, GoRouter, flutter_dotenv

## Mimari

```mermaid
flowchart LR
    WebClient[NextjsFrontend]
    MobileClient[FlutterMobile]
    Api[DotnetBackend]
    Ai[FastApiAiService]
    Db[(PostgreSQL+pgvector)]
    Disk[(FileStorage uploads)]

    WebClient --> Api
    MobileClient --> Api
    Api --> Disk
    Api --> Db
    Api --> Ai
    Ai --> Api
    Ai --> Disk
```

### Neden bu mimari?

- Backend iş kurallarını ve güvenliği merkezde tutar.
- AI servisinin ayrı olması Python ekosistemi (Gemini, OCR, embedding) ile hızlı geliştirme sağlar.
- Frontend ve mobile aynı backend API sözleşmesini paylaşır.

## Klasör Yapısı

```text
DocuMind/
├─ backend/        # ASP.NET Core API
├─ ai-service/     # FastAPI + OCR + embedding
├─ frontend/       # Next.js web client
├─ mobil/          # Flutter mobile client
└─ DocuMind.sln
```

## Çalışma Prensibi (Akış)

1. Kullanıcı web/mobil üzerinden `PDF` veya `DOCX` yükler.
2. Backend dosyayı `uploads/` altına kaydeder, belge kaydını DB'ye `Processing` durumuyla yazar.
3. Backend arka planda AI servisine `/process` çağrısı yapar.
4. AI servisi:
   - PDF için önce gömülü metni okur
   - metin yoksa OCR fallback uygular
   - DOCX için paragraf + tablo metinlerini çıkarır
   - Gemini ile özet/keyword üretir
   - embedding üretip backend'e döner
5. Backend belgeyi `Completed` durumuna alır.
6. Arama ekranında:
   - isim eşleşmeleri
   - embedding benzerliği
   - keyword/title boost
   hibrit şekilde sıralanır.

## Kurulum

## 1) Gereksinimler

- Git
- .NET SDK 9
- Python 3.10+ (önerilen 3.11+)
- Node.js 18+ ve npm
- PostgreSQL 15+ (ve `pgvector` extension)
- (OCR için) Tesseract
- (mobil için) Flutter SDK

## 2) Repoyu çek

```bash
git clone https://github.com/Akdeniz52/DocuMind.git
cd DocuMind
```

## 3) Veritabanını hazırla

PostgreSQL içinde bir veritabanı oluştur:

```sql
CREATE DATABASE docudb;
\c docudb
CREATE EXTENSION IF NOT EXISTS vector;
```

## 4) Backend kurulumu

```bash
cd backend
dotnet restore
dotnet ef database update
```

Not: `dotnet ef` yüklü değilse:

```bash
dotnet tool install --global dotnet-ef
```

`backend/appsettings.Development.json` içinde en az şu alanları doldur:

- `ConnectionStrings:DefaultConnection`
- `JwtSettings:SecretKey` (32+ karakter güçlü key)
- `Google:ClientId` (Google login kullanacaksan)
- `AIServiceUrl` (varsayılan `http://localhost:8000`)

## 5) AI service kurulumu

```bash
cd ai-service
python -m venv .venv
```

Windows:

```powershell
.venv\Scripts\activate
```

Linux/macOS:

```bash
source .venv/bin/activate
```

Bağımlılıklar:

```bash
pip install -r requirements.txt
```

`ai-service/.env` oluştur:

```env
GEMINI_API_KEY=YOUR_GEMINI_API_KEY
HOST=0.0.0.0
PORT=8000

OCR_ENABLED=true
OCR_DPI=200
OCR_LANG=tur+eng
OCR_MAX_PAGES=100
OCR_MAX_WORKERS=4
# Windows:
TESSERACT_CMD=C:\Program Files\Tesseract-OCR\tesseract.exe
```

## 6) Frontend kurulumu

```bash
cd frontend
npm install
```

`frontend/.env.local` dosyası:

```env
NEXT_PUBLIC_API_URL=http://localhost:5278
```

## 7) Mobile kurulumu (opsiyonel)

```bash
cd mobil
flutter pub get
```

`mobil/.env` dosyası:

```env
# Android emulator
API_BASE_URL=http://10.0.2.2:5278
```

Detaylı mobil kullanım için `mobil/README.md` dosyasına bakabilirsiniz.

## Ortam Değişkenleri

### Backend (`appsettings.Development.json`)

- `ConnectionStrings:DefaultConnection`: PostgreSQL bağlantı cümlesi
- `JwtSettings:SecretKey`: JWT imzalama anahtarı
- `JwtSettings:Issuer`, `JwtSettings:Audience`, `JwtSettings:ExpiryDays`
- `AIServiceUrl`: FastAPI servis adresi
- `Google:ClientId`: Google auth için client id

### AI Service (`ai-service/.env`)

- `GEMINI_API_KEY`: Gemini API anahtarı
- `HOST`, `PORT`: FastAPI bind ayarları
- `OCR_ENABLED`: OCR fallback açık/kapalı
- `OCR_DPI`: OCR kalite/hız dengesi
- `OCR_LANG`: örn. `tur+eng`
- `OCR_MAX_PAGES`: çok büyük PDF'lere koruma limiti
- `OCR_MAX_WORKERS`: paralel OCR worker sayısı
- `TESSERACT_CMD`: yalnızca gerekli ise binary yolu

### Frontend (`frontend/.env.local`)

- `NEXT_PUBLIC_API_URL`: backend base URL

### Mobile (`mobil/.env`)

- `API_BASE_URL`: backend base URL

## Çalıştırma

Her servisi ayrı terminalde başlatın.

### 1) AI Service

```bash
cd ai-service
python main.py
```

Varsayılan: `http://localhost:8000`

### 2) Backend

```bash
cd backend
dotnet run
```

Varsayılan geliştirme URL'si: `http://localhost:5278`

### 3) Frontend

```bash
cd frontend
npm run dev
```

Varsayılan: `http://localhost:3000`

### 4) Mobile (opsiyonel)

```bash
cd mobil
flutter run
```

## API Özeti

### Auth

- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/google`
- `GET /api/auth/me`

### Users

- `GET /api/users/profile`
- `PUT /api/users/profile`

### Documents

- `POST /api/documents/upload`
- `GET /api/documents`
- `GET /api/documents/{id}`
- `GET /api/documents/{id}/file`
- `GET /api/documents/search?q=...`
- `DELETE /api/documents/{id}`

### AI Service

- `GET /health`
- `POST /process`
- `POST /embed`

## OCR (Taranmış PDF) Notları

- Dijital PDF'lerde önce `get_text("text")` kullanılır (hızlı yol).
- Metin bulunamayan sayfalarda Tesseract OCR fallback devreye girer.
- Performans kontrolü için:
  - `OCR_MAX_PAGES`
  - `OCR_MAX_WORKERS`
  - `OCR_DPI`
  ayarlarını ihtiyaçlara göre düzenleyin.
- Çok büyük taranmış belgelerde süre birkaç dakika olabilir.

## Sorun Giderme

- `Could not extract text from PDF file.`
  - PDF tamamen taranmış olabilir.
  - `OCR_ENABLED=true` olduğundan emin olun.
  - `OCR_MAX_PAGES` limitine takılıp takılmadığını loglardan kontrol edin.
  - Tesseract kurulu ve Türkçe language pack yüklü olmalı.

- `TesseractNotFoundError`
  - Windows'ta `TESSERACT_CMD` yolunu doğrulayın.
  - Linux/macOS'ta `tesseract` PATH içinde olmalı.

- Backend AI timeout
  - Backend HTTP client timeout'u 240 sn olarak ayarlı.
  - Gerekirse büyük belgeler için artırın (`AddAIHttpClient`).

- Frontend API'ye bağlanamıyor
  - `frontend/.env.local` içindeki `NEXT_PUBLIC_API_URL` doğru mu kontrol edin.
  - Backend'in gerçekten `5278` portunda çalıştığını doğrulayın.

## Güvenlik Notu

- Gerçek API key, JWT secret ve DB şifrelerini repoya commit etmeyin.
- `.env` dosyalarını yerel ortamda tutun, örnek dosya yaklaşımını tercih edin.

