/// Aturan input formulir yang dipakai bersama, supaya batas dan pesan
/// kesalahannya sama di semua layar.
abstract final class InputLimits {
  static const name = 60;
  static const phone = 20;
  static const brand = 30;
  static const model = 30;
  static const plate = 12;
  static const serviceName = 60;
  static const notes = 500;
  static const promoTitle = 60;
  static const promoCode = 20;

  /// Biaya servis di atas ini hampir pasti salah ketik.
  static const maxCost = 100000000;

  /// Sama dengan batas vehicleKm / kilometer di firestore.rules.
  static const maxKm = 2000000;
  static const minYear = 1980;
}

/// Membaca nominal Rupiah seperti yang diketik orang Indonesia:
/// "350000", "350.000", "Rp 350.000", "350.000,00".
///
/// Titik dianggap pemisah ribuan, koma pemisah desimal. Mengembalikan null
/// bila kosong, bukan angka, tidak terbatas (Infinity/NaN), nol atau
/// negatif, atau di atas [InputLimits.maxCost].
double? parseRupiah(String? input) {
  if (input == null) return null;
  var text =
      input.trim().replaceFirst(RegExp(r'^rp\.?', caseSensitive: false), '');
  text = text.replaceAll(RegExp(r'\s'), '');
  if (!RegExp(r'^\d{1,3}(\.\d{3})*(,\d{1,2})?$|^\d+(,\d{1,2})?$')
      .hasMatch(text)) {
    return null;
  }
  final value = double.tryParse(text.replaceAll('.', '').replaceAll(',', '.'));
  if (value == null || !value.isFinite) return null;
  if (value <= 0 || value > InputLimits.maxCost) return null;
  return value;
}

String? validateRupiah(String? input) {
  if (input == null || input.trim().isEmpty) return 'Biaya wajib diisi';
  if (parseRupiah(input) == null) {
    return 'Masukkan nominal 1 sampai 100.000.000, contoh 350.000';
  }
  return null;
}

/// Diskon promo dalam persen: bilangan bulat 1–100.
int? parseDiscount(String? input) {
  final value = int.tryParse((input ?? '').trim().replaceAll('%', ''));
  if (value == null || value < 1 || value > 100) return null;
  return value;
}

String? validateDiscount(String? input) =>
    parseDiscount(input) == null ? 'Diskon harus angka 1 sampai 100' : null;

String? validateRequired(String? input, {String label = 'Kolom ini'}) =>
    input == null || input.trim().isEmpty ? '$label wajib diisi' : null;

/// Tahun kendaraan: wajib, 1980 sampai tahun depan.
String? validateVehicleYear(String? input, {DateTime? now}) {
  final maxYear = (now ?? DateTime.now()).year + 1;
  final year = int.tryParse((input ?? '').trim());
  if (year == null || year < InputLimits.minYear || year > maxYear) {
    return 'Tahun ${InputLimits.minYear} sampai $maxYear';
  }
  return null;
}

/// Kilometer: boleh kosong (dianggap 0), 0 sampai 2.000.000.
int? parseKm(String? input) {
  final text = (input ?? '').trim();
  if (text.isEmpty) return 0;
  // Angka polos ("35000") atau ribuan bertitik ("35.000"), tanpa tanda.
  if (!RegExp(r'^\d{1,3}(\.\d{3})+$|^\d+$').hasMatch(text)) return null;
  final km = int.tryParse(text.replaceAll('.', ''));
  if (km == null || km < 0 || km > InputLimits.maxKm) return null;
  return km;
}

String? validateKm(String? input) =>
    parseKm(input) == null ? 'Kilometer 0 sampai 2.000.000' : null;
