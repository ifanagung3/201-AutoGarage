# 🚗 201 Auto Garage - Mobile Servis Kendaraan
> **Rancang Bangun Aplikasi Mobile Booking Servis Mobil Berbasis Flutter & Firebase**

[![Flutter](https://img.shields.io/badge/Flutter-3.47.5-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore_%26_Auth-FFCA28?logo=firebase)](https://firebase.google.com)
[![Flutter analyze](https://github.com/ifanagung3/201-AutoGarage/actions/workflows/flutter-analyze.yml/badge.svg)](https://github.com/ifanagung3/201-AutoGarage/actions/workflows/flutter-analyze.yml)

---

## 📑 **DOKUMEN LAPORAN (MODUL 5):**

- 📖 **Laporan Modul 5, audit, diagram, dan script PPT** disimpan di luar repo (folder *Document Projek 201*).
- 🎨 **[Desain UI/UX Figma](https://www.figma.com/file/201-AutoGarage-UI-Design)**

---

## 🌟 **Fitur Utama Aplikasi:**

1. 📱 **Mobile Booking Servis Berantai:**
   - Pemesanan jadwal servis mudah (Pilih Layanan → Tanggal → Jam → Konfirmasi Booking).
2. 📊 **Real-time Status Tracking:**
   - Pelacakan pengerjaan mobil live berbasis Cloud Firestore (*Menunggu → Pengecekan → Pengerjaan → Quality Check → Selesai*).
3. 🔒 **Multi-Platform Authentication:**
   - Sign In & Sign Up via Email/Password, Google Sign-In, dan Facebook.
4. 🛡️ **Seamless Back Navigation (`PopScope`):**
   - Bebas error navigasi pada seluruh 17+ layar.
5. 🛠️ **Dashboard Admin Management:**
   - Pengelolaan antrean booking dan pengubahan status servis real-time.

---

## 💻 **Kodingan Utama (*Source Code Snippets*):**

### 1. **Live Stream Status Servis Firestore (`booking_service.dart`):**
```dart
Stream<List<BookingModel>> streamActiveBookings() {
  final uid = _auth.currentUser?.uid;
  if (uid == null) return Stream.value([]);

  return _db.collection('bookings')
      .where('userId', isEqualTo: uid)
      .where('status', whereIn: ['Menunggu', 'Proses Pengecekan', 'Sedang Dikerjakan', 'Quality Check'])
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => BookingModel.fromFirestore(doc.data(), doc.id))
          .toList());
}
```

### 2. **Navigasi Tombol Back Safe Guard (`PopScope`):**
```dart
PopScope(
  canPop: false,
  onPopInvokedWithResult: (bool didPop, Object? result) {
    if (!didPop) _handleBack(context);
  },
  child: Scaffold(...),
)
```

---

## ⚡ **Cara Menjalankan Aplikasi:**

### 1. Jalankan Aplikasi Flutter:
```bash
flutter pub get
flutter run
```

Kalkulator memakai harga katalog di aplikasi, tanpa server. Konfirmasi booking
menampilkan harga katalog dan, di sampingnya, prediksi Random Forest dari REST
API. Bila API tidak bisa dihubungi, booking tetap berjalan dengan harga katalog.

### 2. Jalankan API Prediksi (Random Forest):
```bash
cd python_backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python siapkan_data.py <folder Trust> <data_wo.xlsx>
.venv/bin/python train_model.py
.venv/bin/python app.py
```

Data latihnya masih data sementara dari dua bengkel lain (mobil dan motor),
bukan data 201 Auto Garage. Data dan model hasil latihan tidak masuk Git.
Ganti Ban, Tuning ECU, Purging Diesel, dan Downpipe belum punya contoh yang
cukup, jadi API menjawab 422 dan aplikasi menulis "Belum tersedia".

API berjalan di port `5001`. Build debug di emulator Android dan simulator iOS
langsung memakai server di komputer yang sama. Untuk **ponsel fisik**, pastikan
ponsel dan komputer berada di jaringan yang sama, lalu berikan alamat IPv4
komputer:

```bash
flutter run -d <device-id> --dart-define=ML_API_URL=http://<IP-KOMPUTER>:5001/predict
```

Kalau router memblokir sambungan antarperangkat, colokkan iPhone ke Mac dan pakai
nama Mac: `http://<LocalHostName>.local:5001/predict` (`scutil --get LocalHostName`).

HTTP hanya diizinkan pada build debug dan profile untuk localhost, nama `.local`,
atau jaringan privat.
Build release harus diberi URL HTTPS yang telah di-deploy, misalnya
`--dart-define=ML_API_URL=https://api.example.com/predict`; tanpa itu estimasi
ditulis "Belum tersedia".

---

**© 2026 201 Auto Garage - Mobile Servis Kendaraan**

