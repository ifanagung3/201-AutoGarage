# 🍏 Panduan Audit, Pemulihan & Kesiapan Produksi Platform iOS
## Proyek: 201 Auto Garage (`auto_garage_201`)
*Dokumen Kesiapan Teknis, Pemulihan Folder, Konfigurasi Xcode, Privasi Apple, dan Checklist App Store*

---

## 1. Ringkasan Eksekutif & Status Platform iOS

Saat audit awal, direktori `ios/` pada proyek **201 Auto Garage** terhapus dari *working tree* dan berstatus *staged as deleted*. Direktori tersebut kini sudah dipulihkan dari Git. Build iOS sudah dicoba: Xcode menyelesaikan paket Swift, lalu Flutter berhenti saat menandatangani `Flutter.framework` karena artefak build membawa metadata Finder/File Provider dari workspace iCloud. Target Runner belum selesai dikompilasi. URL Schemes Google Sign-In, konfigurasi Firebase iOS, deklarasi privasi, Bundle ID, serta aset native juga perlu ditinjau.

| Parameter | Status Saat Ini | Rekomendasi Target |
| :--- | :--- | :--- |
| **Folder `ios/`** | Dipulihkan dari Git; build belum diverifikasi ⚠️ | Lengkapi konfigurasi lokal lalu validasi build |
| **Firebase iOS config** | `GoogleService-Info.plist` tidak tersedia di workspace ⛔ | Tambahkan konfigurasi iOS dari Firebase Console secara lokal |
| **Bundle Identifier** | `com.autogarage.autoGarage201` ⚠️ | Selaraskan dengan App Store ID |
| **iOS Deployment Target** | iOS 15.0 (di pbxproj lama) | iOS 15.0+ |
| **Google Sign-In Schemes** | Belum dikonfigurasi di `Info.plist` ⛔ | Tambahkan `CFBundleURLTypes` |
| **Privacy Manifest (`xcprivacy`)** | Belum ada ⛔ (Wajib Apple 2024+) | Buat `PrivacyInfo.xcprivacy` |
| **Privacy Usage Descriptions** | Belum ada di `Info.plist` ⚠️ | Tambahkan Camera, Photos, Location |
| **App Icons & Storyboard** | Icon default Flutter & template kosong ⚠️ | Aset logo resmi 1024x1024 & Storyboard |
| **Apple Signing & Team ID** | `DEVELOPMENT_TEAM` kosong | Konfigurasi Apple Developer Account |

---

## 2. Status Pemulihan Folder `ios/`

Folder `ios/` telah dipulihkan dari Git dan penghapusannya tidak lagi di-stage. Xcode berhasil menemukan skema `Runner` dan menyelesaikan paket Swift, tetapi build berhenti sebelum kompilasi target aplikasi karena penandatanganan framework Flutter menolak metadata Finder/File Provider pada artefak di workspace iCloud. Ulangi build dari workspace lokal di luar iCloud. Pastikan `GoogleService-Info.plist` tersedia secara lokal sebelum menjalankan aplikasi; jangan regenerasi folder kecuali konfigurasi native yang dipulihkan memang perlu diganti.

---

## 3. Masalah Kritis & Langkah Konfigurasi Teknis

### 3.1. Konfigurasi URL Schemes Google Sign-In (`Info.plist`)
Di `lib/services/auth_service.dart`, aplikasi memanggil fungsi otentikasi Google:
```dart
final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
```
Pada sistem operasi iOS, plugin `google_sign_in` **wajib** mendaftarkan skema URL balik (*Reversed Client ID*) di `ios/Runner/Info.plist`. Jika skema ini tidak ada, aplikasi akan langsung *crash* dengan pengecualian `PlatformException`.

#### Langkah Konfigurasi:
1. Buka file konfigurasi Google iOS (atau dapatkan Client ID dari Google Cloud Console).
2. Temukan nilai `REVERSED_CLIENT_ID` di `GoogleService-Info.plist` untuk aplikasi iOS. Jangan memakai OAuth client ID Android dari `google-services.json`.
3. Tambahkan ke dalam `ios/Runner/Info.plist` di dalam tag `<dict>` utama:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- Ganti dengan REVERSED_CLIENT_ID Anda -->
            <string>com.googleusercontent.apps.&lt;IOS_CLIENT_ID&gt;</string>
        </array>
    </dict>
</array>
```

---

### 3.2. Deklarasi Izin Privasi (*Privacy Usage Descriptions*) di `Info.plist`
Apple App Store menolak secara otomatis (*binary rejection*) aplikasi yang mengakses fitur perangkat tanpa menyertakan teks penjelasan yang jelas kepada pengguna.

Tambahkan baris berikut ke `ios/Runner/Info.plist`:

```xml
<!-- Deskripsi Izin Akses Kamera -->
<key>NSCameraUsageDescription</key>
<string>Aplikasi 201 Auto Garage memerlukan akses kamera untuk mengambil foto profil pengguna dan foto kondisi kendaraan saat pemesanan servis.</string>

<!-- Deskripsi Izin Akses Galeri Foto -->
<key>NSPhotoLibraryUsageDescription</key>
<string>Aplikasi 201 Auto Garage memerlukan akses galeri foto untuk mengunggah gambar kendaraan dan dokumen pendukung servis.</string>

<!-- Deskripsi Izin Akses Lokasi -->
<key>NSLocationWhenInUseUsageDescription</key>
<string>Aplikasi 201 Auto Garage memerlukan lokasi Anda untuk menunjukkan rute ke bengkel terdekat dan memudahkan layanan servis darurat.</string>
```

---

### 3.3. Pembuatan Privacy Manifest (`PrivacyInfo.xcprivacy`)
Mulai Mei 2024, Apple mewajibkan semua aplikasi di App Store yang menggunakan API sensitif (seperti `NSPrivacyAccessedAPICategoryUserDefaults` yang dipakai oleh `shared_preferences`) untuk menyertakan file `PrivacyInfo.xcprivacy`.

Buat file baru di `ios/Runner/PrivacyInfo.xcprivacy`:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyTracking</key>
    <false/>
    <key>NSPrivacyTrackingDomains</key>
    <array/>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <!-- Deklarasi Akses UserDefaults dari shared_preferences -->
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array>
                <string>CA92.1</string>
            </array>
        </dict>
    </array>
    <key>NSPrivacyCollectedDataTypes</key>
    <array/>
</dict>
</plist>
```
*Pastikan file ini dimasukkan ke dalam target `Runner` di Xcode.*

---

### 3.4. Konfigurasi Jaringan Lokal & App Transport Security (ATS)
Pada `lib/services/random_forest_service.dart`:
```dart
defaultValue: kDebugMode ? 'http://10.0.2.2:5000/predict' : ''
```
- Alamat `10.0.2.2` adalah alias localhost khusus emulator Android. Di **iOS Simulator**, aplikasi tidak akan dapat tersambung (harus menggunakan `http://127.0.0.1:5000` atau `http://localhost:5000`).
- iOS secara ketat memblokir koneksi HTTP biasa (*plaintext*). Untuk memungkinkan pengujian lokal pada masa pengembangan, tambahkan pengecualian ke `ios/Runner/Info.plist`:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```
*Catatan: Pada tahap produksi rilis, backend Python wajib di-hosting dengan sertifikat SSL/TLS valid (HTTPS).*

---

### 3.5. App Icons & Launch Screen iOS
File icon di `ios/Runner/Assets.xcassets/AppIcon.appiconset/` saat ini masih berupa icon bawaan template Flutter.

#### Langkah Pembuatan Aset Icon iOS:
Gunakan gambar resolusi tinggi yang sudah tersedia: `assets/images/201_auto_garage_brand_hd.png` atau `assets/images/logo_201_auto_garage.png`.

1. Pastikan icon berukuran **1024x1024 px** tanpa transparansi (*no alpha channel*, latar belakang solid warna bengkel `#0B0E13` atau `#0F172A`) untuk memenuhi syarat App Store Icon.
2. Gunakan `flutter_launcher_icons` pada `pubspec.yaml`:
   ```yaml
   flutter_launcher_icons:
     ios: true
     image_path: "assets/images/logo_201_auto_garage.png"
     remove_alpha_ios: true
   ```
3. Update `ios/Runner/Base.lproj/LaunchScreen.storyboard` agar menampilkan logo resmi 201 Auto Garage di bagian tengah layar dengan background gelap senada tema bengkel.

---

### 3.6. Penataan Bundle Identifier & Apple Developer Team
1. Pada `ios/Runner.xcodeproj/project.pbxproj`, nilai `PRODUCT_BUNDLE_IDENTIFIER` adalah `com.autogarage.autoGarage201`.
   - Pastikan ID ini terdaftar di portal Apple Developer (**Identifiers -> App IDs**).
   - Selaraskan dengan identitas tim pada Xcode:
     - Buka proyek di Xcode: `open ios/Runner.xcworkspace`
     - Pilih target **Runner** -> tab **Signing & Capabilities**.
     - Pilih akun Apple Developer pada menu **Team** dan pastikan **Automatically manage signing** aktif.
2. Minimum Deployment Target disarankan tetap di **iOS 15.0** atau disesuaikan dengan kebutuhan library Flutter terkini.

---

### 3.7. Konfigurasi Podfile iOS
Pastikan file `ios/Podfile` memiliki target platform yang jelas:
```ruby
platform :ios, '15.0'

# Nonaktifkan warning dari third-party pods
inhibit_all_warnings!

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
    end
  end
end
```

---

## 4. Checklist Kesiapan Rilis Apple App Store (TestFlight & App Store)

- [ ] Folder `ios/` telah dipulihkan dan di-generate ulang dengan `pod install`.
- [ ] URL Schemes Google Sign-In (`CFBundleURLSchemes`) telah terdaftar di `Info.plist`.
- [ ] Keterangan izin privasi (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`) telah ditulis dalam bahasa yang jelas dan ramah pengguna.
- [ ] File `PrivacyInfo.xcprivacy` telah dibuat dan dimasukkan ke dalam target build Xcode.
- [ ] Icon aplikasi 1024x1024 telah dibuat tanpa *alpha channel* (transparansi).
- [ ] Launch Screen Storyboard telah diperbarui dengan visual resmi bengkel.
- [ ] Akun Apple Developer Team dan Provisioning Profile telah terhubung di Xcode.
- [ ] Uji coba build iOS berhasil tanpa error kode atau linking:
  ```bash
  flutter build ios --no-codesign
  ```
- [ ] Uji coba build arsip rilis (*Archive/IPA*):
  ```bash
  flutter build ipa --release
  ```
- [ ] Unggah ke TestFlight menggunakan Transporter atau Xcode Organizer untuk pengujian beta internal.
