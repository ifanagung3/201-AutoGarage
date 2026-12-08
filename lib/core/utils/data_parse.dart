import 'package:cloud_firestore/cloud_firestore.dart';

// Pembaca nilai Firestore yang toleran.
//
// Dokumen bisa ditulis oleh versi aplikasi lain atau diedit langsung di
// Firebase Console, jadi angka bisa datang sebagai `2.0` atau `"2020"`, dan
// tanggal sebagai teks. Fungsi di sini menerima bentuk-bentuk itu dan
// mengembalikan [fallback] untuk yang tidak bisa dibaca, alih-alih crash.

int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  final number = asDouble(value, fallback: double.nan);
  return number.isFinite ? number.round() : fallback;
}

double asDouble(Object? value, {double fallback = 0}) {
  final number = switch (value) {
    num n => n.toDouble(),
    String s => double.tryParse(s.trim()),
    _ => null,
  };
  return number != null && number.isFinite ? number : fallback;
}

String asString(Object? value, {String fallback = ''}) {
  if (value is String) return value;
  if (value == null) return fallback;
  return value.toString();
}

String? asStringOrNull(Object? value) {
  if (value == null) return null;
  final text = asString(value);
  return text.isEmpty ? null : text;
}

DateTime? asDateOrNull(Object? value) => switch (value) {
      Timestamp t => t.toDate(),
      DateTime d => d,
      // DateTime hanya mendukung ±8.64e15 ms; di luar itu dianggap rusak.
      // Tanpa abs(): abs() bilangan int terkecil meluap dan tetap negatif.
      int ms when ms >= -8640000000000000 && ms <= 8640000000000000 =>
        DateTime.fromMillisecondsSinceEpoch(ms),
      String s => _strictDate(s.trim()),
      _ => null,
    };

/// DateTime.tryParse menggeser tanggal mustahil ("2026-02-30" jadi 2 Maret),
/// jadi hasilnya dicocokkan lagi dengan tahun-bulan-hari yang ditulis.
DateTime? _strictDate(String text) {
  final parsed = DateTime.tryParse(text);
  final ymd = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (parsed == null || ymd == null) return parsed;
  final sameDay = parsed.year == int.parse(ymd[1]!) &&
      parsed.month == int.parse(ymd[2]!) &&
      parsed.day == int.parse(ymd[3]!);
  return sameDay ? parsed : null;
}
