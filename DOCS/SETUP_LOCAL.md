# Panduan Setup Lokal

## Firebase Emulator lokal — tanpa login Google / MFA

Mode lokal menggunakan proyek terpisah **`demo-autogarage`** untuk Authentication
(email/password) dan Firestore. Akun serta kendaraan uji terpisah dari produksi.
Semua layanan aplikasi memakai Firebase app demo yang sama. Login Google dan
pengiriman OTP lewat EmailJS tidak dijalankan pada mode lokal.

Node.js 22, Java 21 (Eclipse Temurin), dan Firebase CLI sudah dipasang pada folder
`.local-tools/` di Mac ini. Folder runtime tidak disertakan di Git. Pada komputer
lain, pasang Node.js 22 dan Java 21, lalu jalankan
`npm install --prefix .local-tools/firebase firebase-tools@15.35.0`.

1. Dari terminal di folder proyek, mulai emulator:

   ```sh
   bash scripts/firebase-local.sh
   ```

2. Buka **http://127.0.0.1:4000** untuk melihat akun dan data Firestore lokal.
3. Di VS Code, pilih **Run and Debug → AutoGarage — Firebase Lokal** lalu tekan F5.
   Alternatif terminal untuk Android Emulator:

   ```sh
   flutter run --dart-define=USE_FIREBASE_EMULATORS=true
   ```

4. Daftar dengan email/password uji, isi kendaraan, lalu periksa **Kendaraan Saya**
   atau tab Firestore di Emulator UI. Akun Firebase produksi tidak tersedia pada
   emulator; buat akun uji baru. Banner **LOKAL** menandai mode emulator.
5. Hentikan emulator dengan Ctrl+C satu kali dan tunggu ekspor selesai. Data
   disimpan ke `.emulator-data/` dan otomatis dimuat kembali saat dijalankan ulang.

Task **Firebase: Mulai Emulator Lokal** juga tersedia lewat Terminal → Run Task
di VS Code. Jalankan satu emulator saja; jangan mulai task jika terminal sudah
menjalankannya.

Android Emulator memakai `10.0.2.2` untuk mencapai Mac. Emulator Firebase hanya
mendengarkan loopback Mac. Untuk HP Android fisik via USB, gunakan port reverse:

```sh
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

Android SDK dan perangkat/emulator Android tetap diperlukan untuk menjalankan
aplikasi Android. Firebase Emulator menggantikan backend untuk pengembangan,
bukan emulator perangkat Android. Build release menolak mode Firebase lokal.

Pengujian lokal backend (jalankan ketika emulator aktif):

```sh
python3 scripts/test_firebase_local.py
flutter test
```

Tes backend membuat akun sementara, memeriksa simpan/baca/update/hapus kendaraan,
serta penolakan akses lintas akun, akses tanpa login dan eskalasi role. Akun uji
dihapus setelah tes berhasil; dokumen profil uji tetap lokal. Untuk menjalankan
tes dengan emulator sementara yang berhenti otomatis:

```sh
bash scripts/firebase-local.sh exec 'python3 scripts/test_firebase_local.py'
```

Referensi: https://firebase.google.com/docs/emulator-suite/connect_auth dan
https://firebase.google.com/docs/emulator-suite/connect_firestore

Tanpa Android SDK, aplikasi juga dapat dicoba di browser lewat web-server Flutter
(dengan emulator backend tetap aktif):

```sh
flutter run -d web-server --web-hostname=127.0.0.1 --web-port=5050 --dart-define=USE_FIREBASE_EMULATORS=true
```

Buka http://127.0.0.1:5050. Cara ini tidak membutuhkan Chrome terpasang, tetapi
debugging browser lebih terbatas dibanding target Chrome Flutter.

Versi lokal sekarang berbasis GitHub `60dd533`. Data kendaraan memakai koleksi
`vehicles` dengan field `userId`, `brand`, `model`, `platNumber`, `year`, dan
`kilometer`, sesuai alur booking terbaru. Pendaftaran berlanjut dari profil ke
input kendaraan; sesudah kendaraan tersimpan, pengguna masuk ke Beranda.

### Pengujian admin lokal

Halaman `/admin-login` dapat dibuka tanpa login. Hanya `/admin` dan subhalamannya
yang memerlukan akun dengan `users/{uid}.role == 'admin'`. Email yang mengandung
kata admin tidak memberikan hak khusus. Akun pelanggan tidak boleh mengubah
role sendiri. Pengujian backend memakai administrator sementara di emulator dan
membersihkan akun/dokumen uji setelah selesai:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test_admin_local.py
flutter test test/admin_access_flow_test.dart
```

Tes mencakup akses login admin, penolakan pelanggan, navigasi saat login masih
berjalan, kesalahan pemuatan data, pembaruan booking/servis/estimasi dan
pengelolaan promo. Tidak ada akun admin atau perubahan aturan yang diterapkan ke
produksi.
