import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auto_garage_201/models/service_estimation_model.dart';
import 'package:auto_garage_201/services/random_forest_service.dart';
import 'package:auto_garage_201/services/cache_service.dart';

void main() {
  group('Random Forest Service Unit Tests', () {
    setUp(() {
      // Clear cache before each test
      CacheService.instance.clear();
    });

    test('predictCost returns valid estimation result and positive values', () {
      final input = ServiceEstimationInput(
        category: 'Tune Up',
        vehicleType: 'MPV',
        year: 2018,
        kilometer: 75000,
        replaceEngineOil: true,
        replaceFilter: true,
      );

      final result = RandomForestService.instance.predictCost(input);

      expect(result.estimatedCost, greaterThan(0));
      expect(result.minCost, lessThanOrEqualTo(result.estimatedCost));
      expect(result.maxCost, greaterThanOrEqualTo(result.estimatedCost));
      expect(result.confidenceScore, isNull);
    });

    test('vehicle type affects the local estimate', () {
      final service = RandomForestService.instance;
      final estimates = [
        'MPV',
        'SUV',
        'Sedan',
        'Hatchback',
        'City Car',
      ]
          .map(
            (type) => service
                .predictCost(
                  ServiceEstimationInput(
                    category: 'Servis Rutin',
                    vehicleType: type,
                    year: 2018,
                    kilometer: 75000,
                    // Tipe bodi hanya mengubah harga suku cadang.
                    replaceEngineOil: true,
                  ),
                )
                .estimatedCost,
          )
          .toSet();

      expect(estimates, hasLength(5));
    });

    test('model metrics are unavailable until actual samples are evaluated',
        () {
      final metrics = RandomForestService.instance.getModelMetrics();

      expect(metrics.sampleCount, 0);
      expect(metrics.mape, isNull);
      expect(metrics.rSquared, isNull);
      expect(metrics.rmse, isNull);
    });

    test('evaluation metrics are calculated from actual sample costs', () {
      final service = RandomForestService.instance;
      final input = ServiceEstimationInput(
        category: 'Tune Up',
        vehicleType: 'MPV',
        year: 2018,
        kilometer: 75000,
        replaceEngineOil: true,
        replaceFilter: true,
      );
      final prediction = service.predictCost(input).estimatedCost;
      final metrics = service.evaluateModel([
        ModelEvaluationSample(input: input, actualCost: prediction * 1.1),
        ModelEvaluationSample(input: input, actualCost: prediction * 0.9),
      ]);

      expect(metrics.sampleCount, 2);
      expect(metrics.mape, closeTo(10.1010101, 0.0001));
      expect(metrics.rSquared, isNotNull);
      expect(metrics.rmse, greaterThan(0));
      expect(service.getModelMetrics().sampleCount, 2);
    });

    test('evaluation rejects empty or invalid actual-cost samples', () {
      final service = RandomForestService.instance;
      expect(() => service.evaluateModel([]), throwsArgumentError);
      expect(
        () => service.evaluateModel([
          ModelEvaluationSample(
            input: ServiceEstimationInput(
              category: 'Servis Rutin',
              vehicleType: 'MPV',
              year: 2020,
              kilometer: 10000,
            ),
            actualCost: 0,
          ),
        ]),
        throwsArgumentError,
      );
    });

    test(
        'predictViaApi fallback when server offline produces non-zero estimation',
        () async {
      final apiResult = await RandomForestService.instance.predictViaApi(
        carBrand: 'Toyota',
        carModel: 'Avanza',
        carYear: 2018,
        serviceType: 'Tune Up',
        mileage: 75000,
        componentCount: 5,
      );

      expect(apiResult.estimatedCost, greaterThan(0));
      expect(apiResult.recommendation.isNotEmpty, isTrue);
    });

    test('predictViaApi rejects non-local HTTP URLs', () async {
      final service = RandomForestService.instance;
      final originalUrl = service.apiUrl;
      addTearDown(() => service.apiUrl = originalUrl);
      service.apiUrl = 'http://example.com/predict';

      var requests = 0;
      final result = await http.runWithClient(
        () => service.predictViaApi(
          carBrand: 'URL Guard',
          carModel: 'Test',
          carYear: 2020,
          serviceType: 'Tune Up',
          mileage: 10000,
          componentCount: 1,
        ),
        () => MockClient((_) async {
          requests++;
          return http.Response('{"estimated_cost": 1}', 200);
        }),
      );

      expect(requests, 0);
      expect(result.isFromRemoteApi, isFalse);
      expect(result.estimatedCost, greaterThan(0));
    });

    test('predictViaApi uses cache for identical requests', () async {
      // First call
      final result1 = await RandomForestService.instance.predictViaApi(
        carBrand: 'Toyota',
        carModel: 'Avanza',
        carYear: 2020,
        serviceType: 'Servis Rutin',
        mileage: 50000,
        componentCount: 3,
      );

      // Second identical call should be faster (from cache)
      final result2 = await RandomForestService.instance.predictViaApi(
        carBrand: 'Toyota',
        carModel: 'Avanza',
        carYear: 2020,
        serviceType: 'Servis Rutin',
        mileage: 50000,
        componentCount: 3,
      );

      // Results should be identical
      expect(result1.estimatedCost, equals(result2.estimatedCost));
    });

    test('CacheService stores and retrieves values correctly', () {
      final cache = CacheService.instance;

      cache.set('test_key', 'test_value');

      expect(cache.has('test_key'), isTrue);
      expect(cache.get<String>('test_key'), equals('test_value'));
    });

    test('CacheService respects TTL expiration', () async {
      final cache = CacheService.instance;

      // Set with 1 second TTL
      cache.set('expire_key', 'expire_value', ttl: const Duration(seconds: 1));

      expect(cache.has('expire_key'), isTrue);

      // Wait for expiration
      await Future.delayed(const Duration(seconds: 2));

      expect(cache.has('expire_key'), isFalse);
      expect(cache.get<String>('expire_key'), isNull);
    });

    test('CacheService.generateKey creates consistent keys', () {
      final key1 = CacheService.generateKey('prefix', {'a': 1, 'b': 2});
      final key2 = CacheService.generateKey('prefix', {'b': 2, 'a': 1});

      // Keys should be identical regardless of parameter order
      expect(key1, equals(key2));
    });
  });
}
