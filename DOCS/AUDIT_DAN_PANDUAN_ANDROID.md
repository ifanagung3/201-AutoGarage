# 📋 Panduan Audit & Kesiapan Produksi Platform Android
## Proyek: 201 Auto Garage (`auto_garage_201`)
*Dokumen Kesiapan Teknis, Konfigurasi Gradle, Keamanan Rilis, dan Checklist Google Play Store*

---

## 1. Ringkasan Eksekutif & Status Platform Android

Proyek **201 Auto Garage** sudah memiliki integrasi Firebase dan konfigurasi release signing yang menolak build rilis tanpa keystore. File `key.properties` dan keystore memang belum disediakan di repo. Build Android belum dapat diverifikasi di lingkungan audit ini karena Android SDK tidak tersedia; aset ikon dan beberapa fitur native juga masih perlu ditinjau.

| Parameter | Status Saat Ini | Rekomendasi Target |
| :--- | :--- | :--- |
| **Application ID / Package** | `com.autogarage.auto_garage_201` | Pertahankan untuk konsistensi |
| **App Name (Label)** | `201 Auto Garage` ✅ | Sudah sesuai |
| **Build Scripts** | Root memakai Kotlin DSL; modul app memakai Groovy. Tidak ada duplikat script app. | Validasi versi plugin saat Android SDK tersedia |
| **Release Signing** | Konfigurasi ada; keystore dan `key.properties` lokal belum tersedia ⚠️ | Buat keystore upload dan uji build rilis |
| **App Icons** | Icon template Flutter burung (default) ⚠️ | Adaptive Icons dengan Logo Resmi |
| **Native Splash Screen** | Putih polos (kode di-comment) ⚠️ | Brand Dark Navy + Logo Bengkel |
| **Fitur Native (Kamera, Lokasi)** | UI dummy tanpa plugin native ⚠️ | Integrasi `geolocator` & `image_picker` |

---

## 2. Masalah Kritis & Langkah Perbaikan Teknis

### 2.1. Validasi Konfigurasi Gradle
Konfigurasi saat ini memakai `android/settings.gradle.kts` dan `android/build.gradle.kts` pada level root, serta `android/app/build.gradle` pada modul aplikasi. Ketiganya berada pada level berbeda; tidak ada `android/app/build.gradle.kts` yang menduplikasi script modul.

Versi AGP `9.1.0`, Kotlin `2.4.0`, dan Gradle wrapper `9.3.1` tercantum di konfigurasi. Build belum mencapai tahap Gradle pada audit ini karena Android SDK tidak ditemukan, jadi kompatibilitas versi tersebut masih belum terverifikasi. Jalankan build debug dan release pada mesin yang memiliki Android SDK sebelum menetapkan perubahan versi.

---

### 2.2. Konfigurasi Release Signing (`key.properties` & Upload Keystore)
Pada `android/app/build.gradle`, terdapat proteksi yang akan membatalkan build release jika keystore tidak ditemukan:
```groovy
if (releaseTaskRequested && !keystorePropertiesFile.exists()) {
    throw new GradleException('Release signing is not configured. Create android/key.properties; see android/RELEASE_SIGNING.md.')
}
```

#### Langkah Pembuatan Keystore:
Jalankan perintah berikut di terminal:
```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks \
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 \
  -alias autogarage201 -keypass KATA_SANDI_ANDA -storepass KATA_SANDI_ANDA \
  -dname "CN=201 Auto Garage, OU=Mobile, O=AutoGarage, L=Jakarta, ST=DKI, C=ID"
```

Buat file `android/key.properties` (pastikan file ini tetap ada di dalam `.gitignore` agar tidak bocor):
```properties
storePassword=KATA_SANDI_ANDA
keyPassword=KATA_SANDI_ANDA
keyAlias=autogarage201
storeFile=app/upload-keystore.jks
```

---

### 2.3. Nama Tampilan Aplikasi (*App Label*)
Label di `android/app/src/main/AndroidManifest.xml` sudah menggunakan nama `201 Auto Garage`:
```xml
<application
    android:label="201 Auto Garage"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher">
```
Jika ingin mengelola label melalui resource, definisikan string berikut:
```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">201 Auto Garage</string>
</resources>
```
Dan gunakan `android:label="@string/app_name"`.

---

### 2.4. Pembaruan App Icon & Adaptive Icons (Android 8.0+)
Icon saat ini di `android/app/src/main/res/mipmap-*/ic_launcher.png` masih berupa template default burung Flutter.

#### Langkah Pembuatan Icon Resmi:
Gunakan aset logo yang tersedia di proyek, misalnya `assets/images/201_auto_garage_brand_hd.png`.
Tambahkan paket dev `flutter_launcher_icons` ke `pubspec.yaml`:
```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.13.1

flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/images/201_auto_garage_brand_hd.png"
  min_sdk_android: 21
  adaptive_icon_background: "#0F172A" # Dark Navy sesuai tema bengkel
  adaptive_icon_foreground: "assets/images/201_auto_garage_brand_hd.png"
```
Jalankan:
```bash
dart run flutter_launcher_icons
```

---

### 2.5. Kustomisasi Splash Screen Native Android
Saat cold start, aplikasi saat ini hanya menampilkan layar putih polos karena drawable `launch_background.xml` belum mengaktifkan layer bitmap logo.

Buka `android/app/src/main/res/drawable/launch_background.xml` dan `android/app/src/main/res/drawable-v21/launch_background.xml`:
```xml
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Warna background Dark Navy tema 201 Auto Garage -->
    <item android:drawable="@color/splash_background" />

    <item>
        <bitmap
            android:gravity="center"
            android:src="@drawable/splash_logo" />
    </item>
</layer-list>
```
Tambahkan warna di `android/app/src/main/res/values/colors.xml`:
```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="splash_background">#0B0E13</color>
</resources>
```

---

### 2.6. Deklarasi Izin Android (`AndroidManifest.xml`)
Periksa izin-izin yang diperlukan di `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Koneksi Internet & Jaringan (Sudah ada) -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />

    <!-- Notifikasi untuk Android 13 (API level 33+) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

    <!-- Lokasi Bengkel & Pelanggan (jika mengaktifkan fitur lokasi riil) -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />

    <!-- Akses Kamera & Galeri (untuk upload foto profil / foto STNK / kondisi mobil) -->
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" /> <!-- Android 13+ -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />

    <application ...>
        ...
    </application>
</manifest>
```

---

### 2.7. Proteksi Kode & R8 Rules (`proguard-rules.pro`)
Untuk mencegah *crash* saat APK/AAB di-minified dan di-obfuscate untuk rilis:
Buat file `android/app/proguard-rules.pro`:
```pro
# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Model Serialization & Firebase
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keepclassmembers class * {
    @com.google.errorprone.annotations.** *;
}
```
Aktifkan di `android/app/build.gradle`:
```groovy
buildTypes {
    release {
        signingConfig signingConfigs.release
        minifyEnabled true
        shrinkResources true
        proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
    }
}
```

---

## 3. Integrasi Fitur Native di Level Aplikasi Flutter (`lib/`)

1. **Aktifkan Pemilihan Foto Profil di `EditProfilScreen`:**
   - Tambahkan dependensi `image_picker: ^1.1.2` ke `pubspec.yaml`.
   - Bungkus tombol kamera bulat merah dengan `GestureDetector(onTap: _pickImage)`.
2. **Aktifkan Izin Lokasi di `AllowLocationScreen`:**
   - Tambahkan dependensi `permission_handler: ^11.3.1` atau `geolocator: ^13.0.1`.
   - Ganti `context.goNamed('allowNotification')` langsung menjadi pengecekan `await Geolocator.requestPermission()`.
3. **Penyelarasan Host Backend Machine Learning:**
   - URL dapat diatur dengan `--dart-define=ML_API_URL=<URL>`. Build debug menerima HTTP hanya untuk localhost atau jaringan privat; emulator Android memakai `10.0.2.2`. Build release memerlukan URL HTTPS yang telah di-deploy.

---

## 4. Checklist Kesiapan Rilis Google Play Store

- [ ] Verifikasi build debug dan release pada mesin yang memiliki Android SDK.
- [ ] Keystore rilis `upload-keystore.jks` dibuat dan disimpan cadangannya di tempat aman.
- [ ] File `android/key.properties` terkonfigurasi dan diuji.
- [x] `android:label` menggunakan `201 Auto Garage`.
- [ ] Icon launcher resmi dibuat dan terverifikasi di berbagai ukuran layar.
- [ ] Native splash screen memiliki logo dan warna tema bengkel.
- [ ] SHA-1 dan SHA-256 dari upload keystore telah ditambahkan ke Firebase Console & Google Cloud OAuth Client.
- [ ] Uji build release sukses tanpa peringatan fatal:
  ```bash
  flutter build appbundle --release
  ```
- [ ] Uji instalasi APK rilis pada perangkat fisik:
  ```bash
  flutter build apk --release
  adb install -r build/app/outputs/flutter-apk/app-release.apk
  ```
