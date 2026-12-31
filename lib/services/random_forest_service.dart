import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/garage_service.dart';
import '../models/service_estimation_model.dart';
import 'cache_service.dart';

class ModelEvaluationSample {
  final ServiceEstimationInput input;
  final double actualCost;

  const ModelEvaluationSample({
    required this.input,
    required this.actualCost,
  });
}

class ModelEvaluationMetrics {
  final int sampleCount;
  final double? mape;
  final double? rSquared;
  final double? rmse;

  const ModelEvaluationMetrics({
    required this.sampleCount,
    required this.mape,
    required this.rSquared,
    required this.rmse,
  });
}

/// Estimasi biaya servis.
///
/// [predictCost] menghitung dari harga katalog, tanpa model terlatih.
/// [predictViaApi] meminta prediksi model Random Forest di python_backend.
class RandomForestService {
  static final RandomForestService instance = RandomForestService._internal();
  RandomForestService._internal();

  /// Diatur dengan `--dart-define=ML_API_URL=...`. Build debug memakai server
  /// di komputer yang sama; 10.0.2.2 adalah komputer itu dari emulator Android.
  String apiUrl = const String.fromEnvironment('ML_API_URL').isNotEmpty
      ? const String.fromEnvironment('ML_API_URL')
      : !kDebugMode
          ? ''
          : defaultTargetPlatform == TargetPlatform.android
              ? 'http://10.0.2.2:5001/predict'
              : 'http://127.0.0.1:5001/predict';

  static const _apiTimeout = Duration(seconds: 3);

  ModelEvaluationMetrics _modelMetrics = const ModelEvaluationMetrics(
    sampleCount: 0,
    mape: null,
    rSquared: null,
    rmse: null,
  );

  /// Prediksi biaya akhir (jasa dan suku cadang) dari model Random Forest.
  ///
  /// Null bila server tidak bisa dihubungi atau model belum punya data untuk
  /// [serviceName]; tidak pernah diganti hitungan lain.
  Future<double?> predictViaApi({
    required String carBrand,
    required String carModel,
    required int carYear,
    required String serviceName,
    required int mileage,
  }) async {
    final apiUri = Uri.tryParse(apiUrl);
    if (apiUri == null || !_isAllowedApiUri(apiUri)) {
      developer.log(
        'ML API URL must use HTTPS; HTTP is limited to local debug URLs',
        name: 'RandomForestService',
      );
      return null;
    }

    final payload = {
      'car_brand': carBrand,
      'car_model': carModel,
      'car_year': carYear,
      'service_type': serviceName,
      'mileage': mileage,
    };
    final cacheKey = CacheService.generateKey('ml_prediction', payload);
    final cached = CacheService.instance.get<double>(cacheKey);
    if (cached != null) return cached;

    final client = http.Client();
    try {
      final request = http.Request('POST', apiUri)
        ..followRedirects = false
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(payload);
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_apiTimeout);
      if (response.statusCode != 200) {
        developer.log('ML API status=${response.statusCode}',
            name: 'RandomForestService');
        return null;
      }
      final cost =
          (jsonDecode(response.body)['estimated_cost'] as num).toDouble();
      if (!cost.isFinite || cost <= 0) return null;
      CacheService.instance
          .set(cacheKey, cost, ttl: const Duration(minutes: 10));
      return cost;
    } catch (error) {
      developer.log('ML API failed: ${error.runtimeType}',
          name: 'RandomForestService');
      return null;
    } finally {
      client.close();
    }
  }

  bool _isAllowedApiUri(Uri uri) {
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;
    if (uri.scheme == 'https') return true;
    if (kReleaseMode || uri.scheme != 'http') return false;

    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host == '::1' ||
        host == '10.0.2.2' ||
        host.endsWith('.local')) {
      return true;
    }

    final octets = host.split('.').map(int.tryParse).toList();
    if (octets.length != 4 || octets.any((octet) => octet == null)) {
      return false;
    }
    final first = octets[0]!;
    final second = octets[1]!;
    return first == 10 ||
        first == 127 ||
        (first == 192 && second == 168) ||
        (first == 169 && second == 254) ||
        (first == 172 && second >= 16 && second <= 31);
  }

  // Asumsi harga suku cadang untuk MPV; belum dicocokkan dengan nota bengkel.
  static const _engineOilPrice = 180000;
  static const _filterPrice = 65000;
  static const _brakePadPrice = 220000;
  static const _sparkPlugsPrice = 120000;

  /// Harga katalog ditambah suku cadang yang dipilih.
  ///
  /// Harga katalog sama untuk semua kendaraan, jadi tipe bodi hanya mengubah
  /// harga suku cadang. Usia dan jarak tempuh hanya melebarkan batas atas,
  /// karena kendaraan tua lebih sering butuh pekerjaan tambahan.
  ServiceEstimationResult predictCost(ServiceEstimationInput input) {
    final service = GarageServiceCatalog.forEstimation(input.category);
    if (service == null) {
      throw ArgumentError.value(
          input.category, 'category', 'Tidak ada di katalog');
    }

    final sizeFactor = switch (input.vehicleType) {
      'SUV' => 1.12,
      'Sedan' => 1.05,
      'Hatchback' => 0.95,
      'City Car' => 0.90,
      _ => 1.0,
    };
    final parts = (input.replaceEngineOil ? _engineOilPrice : 0) +
        (input.replaceFilter ? _filterPrice : 0) +
        (input.replaceBrakePad ? _brakePadPrice : 0) +
        (input.replaceSparkPlugs ? _sparkPlugsPrice : 0);
    final sparepartCost = _roundPrice(parts * sizeFactor);
    final serviceCost = service.basePrice.toDouble();
    final total = serviceCost + sparepartCost;

    final ageYears = DateTime.now().year - input.year;
    final margin = 0.10 +
        (ageYears > 10 ? 0.10 : 0) +
        (input.kilometer > 100000 ? 0.10 : 0);

    return ServiceEstimationResult(
      estimatedCost: total,
      minCost: total,
      // Harga berentang (Tuning ECU) minimal sampai batas atas katalog.
      maxCost: math.max(
        _roundPrice(total * (1 + margin)),
        (service.maxPrice ?? service.basePrice) + sparepartCost,
      ),
      laborCost: serviceCost,
      sparepartCost: sparepartCost,
      confidenceScore: null,
      featureImportance: const {},
    );
  }

  static double _roundPrice(double value) => (value / 5000).round() * 5000.0;

  ModelEvaluationMetrics evaluateModel(
    List<ModelEvaluationSample> samples,
  ) {
    if (samples.isEmpty) {
      throw ArgumentError.value(samples, 'samples', 'Tidak boleh kosong');
    }

    var absolutePercentageError = 0.0;
    var squaredError = 0.0;
    var meanActual = 0.0;
    for (final sample in samples) {
      if (!sample.actualCost.isFinite || sample.actualCost <= 0) {
        throw ArgumentError.value(
          sample.actualCost,
          'actualCost',
          'Harus berupa angka positif yang valid',
        );
      }
      meanActual += sample.actualCost;
    }
    meanActual /= samples.length;

    var totalSumOfSquares = 0.0;
    for (final sample in samples) {
      final prediction = predictCost(sample.input).estimatedCost;
      final error = prediction - sample.actualCost;
      absolutePercentageError += error.abs() / sample.actualCost;
      squaredError += error * error;
      totalSumOfSquares +=
          (sample.actualCost - meanActual) * (sample.actualCost - meanActual);
    }

    _modelMetrics = ModelEvaluationMetrics(
      sampleCount: samples.length,
      mape: absolutePercentageError / samples.length * 100,
      rSquared:
          totalSumOfSquares == 0 ? null : 1 - squaredError / totalSumOfSquares,
      rmse: math.sqrt(squaredError / samples.length),
    );
    return _modelMetrics;
  }

  ModelEvaluationMetrics getModelMetrics() => _modelMetrics;
}
