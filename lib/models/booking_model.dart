import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/data_parse.dart';

abstract final class BookingStatus {
  static const waiting = 'Menunggu';
  static const inspection = 'Proses Pengecekan';
  static const inProgress = 'Sedang Dikerjakan';
  static const qualityCheck = 'Quality Check';
  static const completed = 'Selesai';
  static const cancelled = 'Dibatalkan';

  static const processing = [inspection, inProgress, qualityCheck];
  static const active = [
    waiting,
    ...processing,
  ];
  static const history = [completed, cancelled];
  static const all = [...active, ...history];
}

class BookingModel {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final String vehicleName;
  final String vehiclePlat;
  final int vehicleYear;
  final int vehicleKm;
  final String serviceName;
  final String? serviceOption;
  final DateTime bookingDate;
  final String bookingTime;
  final double estimatedCost;

  /// Prediksi Random Forest yang dilihat pelanggan saat memesan; null bila
  /// waktu itu tidak tersedia.
  final double? predictedCost;
  final String
      status; // 'Menunggu', 'Proses Pengecekan', 'Sedang Dikerjakan', 'Quality Check', 'Selesai', 'Dibatalkan'
  final int currentStep;
  final int totalSteps;
  final String? notes;
  final DateTime createdAt;

  BookingModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.vehicleName,
    required this.vehiclePlat,
    required this.vehicleYear,
    required this.vehicleKm,
    required this.serviceName,
    this.serviceOption,
    required this.bookingDate,
    required this.bookingTime,
    required this.estimatedCost,
    this.predictedCost,
    required this.status,
    required this.currentStep,
    required this.totalSteps,
    this.notes,
    required this.createdAt,
  });

  /// Toleran terhadap jenis data yang tidak persis (angka sebagai teks,
  /// desimal, tanggal sebagai teks); lihat `data_parse.dart`.
  factory BookingModel.fromFirestore(Map<String, dynamic> data, String docId) {
    final now = DateTime.now();
    final rawSteps = asInt(data['totalSteps'], fallback: 5);
    final totalSteps = rawSteps >= 1 && rawSteps <= 10 ? rawSteps : 5;
    return BookingModel(
      id: docId,
      userId: asString(data['userId']),
      userName: asString(data['userName']),
      userPhone: asString(data['userPhone']),
      vehicleName: asString(data['vehicleName']),
      vehiclePlat: asString(data['vehiclePlat']),
      vehicleYear: asInt(data['vehicleYear']).clamp(0, 2100),
      vehicleKm: asInt(data['vehicleKm']).clamp(0, 9999999),
      serviceName: asString(data['serviceName']),
      serviceOption: asStringOrNull(data['serviceOption']),
      bookingDate: asDateOrNull(data['bookingDate']) ?? now,
      bookingTime: asString(data['bookingTime'], fallback: '09:00'),
      estimatedCost: asDouble(data['estimatedCost']).clamp(0, double.maxFinite),
      predictedCost: data['predictedCost'] == null
          ? null
          : asDouble(data['predictedCost']),
      status: asString(data['status'], fallback: BookingStatus.waiting),
      currentStep: asInt(data['currentStep'], fallback: 1).clamp(0, totalSteps),
      totalSteps: totalSteps,
      notes: asStringOrNull(data['notes']),
      createdAt: asDateOrNull(data['createdAt']) ?? now,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userPhone': userPhone,
      'vehicleName': vehicleName,
      'vehiclePlat': vehiclePlat,
      'vehicleYear': vehicleYear,
      'vehicleKm': vehicleKm,
      'serviceName': serviceName,
      if (serviceOption != null) 'serviceOption': serviceOption,
      'bookingDate': Timestamp.fromDate(bookingDate),
      'bookingTime': bookingTime,
      'estimatedCost': estimatedCost,
      if (predictedCost != null) 'predictedCost': predictedCost,
      'status': status,
      'currentStep': currentStep,
      'totalSteps': totalSteps,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
