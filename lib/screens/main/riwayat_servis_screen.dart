import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_card_hero.dart';

class RiwayatServisScreen extends StatefulWidget {
  const RiwayatServisScreen({super.key, this.bookingsStream});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<BookingModel>>? bookingsStream;

  @override
  State<RiwayatServisScreen> createState() => _RiwayatServisScreenState();
}

class _RiwayatServisScreenState extends State<RiwayatServisScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

    return Scaffold(
      backgroundColor: AppColors.softBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Riwayat Servis',
                    style: context.text.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Histori pengerjaan dan transaksi servis kendaraan Anda',
                    style: context.text.small.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      border: Border.all(color: AppColors.outline),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      onChanged: (value) => setState(
                        () => _searchQuery = value.trim().toLowerCase(),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Cari layanan, mobil, atau ID...',
                        hintStyle: context.text.small.copyWith(
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        icon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.accentRed,
                        ),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              // Wrap: chip turun ke baris berikutnya bila teks diperbesar.
              child: Wrap(
                runSpacing: 8,
                children: [
                  'Semua',
                  BookingStatus.completed,
                  BookingStatus.cancelled,
                ].map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      selectedColor: AppColors.accentRed,
                      labelStyle: context.text.small.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : AppColors.textMuted,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          AppHaptics.selection();
                          setState(() => _selectedFilter = filter);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            // Stream History List
            Expanded(
              child: AppRefresh(
                  builder: (_) => StreamBuilder<List<BookingModel>>(
                        stream: widget.bookingsStream ??
                            BookingService.instance.streamBookingHistory(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const AppSkeletonList(
                                itemHeight: 110,
                                padding: EdgeInsets.symmetric(horizontal: 20));
                          }

                          if (snapshot.hasError) {
                            return const AppErrorState(
                                title: 'Riwayat servis gagal dimuat');
                          }

                          var historyList = snapshot.data ?? [];

                          // Apply Filter Chips
                          if (_selectedFilter != 'Semua') {
                            historyList = historyList
                                .where((item) => item.status == _selectedFilter)
                                .toList();
                          }

                          // Apply Search Query
                          if (_searchQuery.isNotEmpty) {
                            historyList = historyList.where((item) {
                              final service = item.serviceName.toLowerCase();
                              final serviceOption =
                                  item.serviceOption?.toLowerCase() ?? '';
                              final vehicle = item.vehicleName.toLowerCase();
                              final plat = item.vehiclePlat.toLowerCase();
                              final id = item.id.toLowerCase();
                              return service.contains(_searchQuery) ||
                                  serviceOption.contains(_searchQuery) ||
                                  vehicle.contains(_searchQuery) ||
                                  plat.contains(_searchQuery) ||
                                  id.contains(_searchQuery);
                            }).toList();
                          }

                          if (historyList.isEmpty) {
                            return AppEmptyState(
                                icon: Icons.history_toggle_off,
                                title: _searchQuery.isNotEmpty
                                    ? 'Tidak Ada Hasil'
                                    : 'Belum Ada Riwayat Servis',
                                message: _searchQuery.isNotEmpty
                                    ? 'Coba kata kunci lain.'
                                    : 'Servis yang sudah selesai akan tampil di sini.');
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: historyList.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) => AppFadeIn(
                              index: index,
                              child: (() {
                                final item = historyList[index];
                                final formattedDate =
                                    dateFormat.format(item.bookingDate);
                                final isSuccess =
                                    item.status == BookingStatus.completed;

                                return InkWell(
                                  onTap: () => context
                                      .pushNamed('historyDetail', extra: item),
                                  borderRadius: AppRadius.lgAll,
                                  child: AppCardHero(
                                      tag: 'booking-${item.id}',
                                      color: AppColors.cardBg,
                                      borderRadius: AppRadius.lgAll,
                                      child: Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardBg,
                                          border: Border.all(
                                              color: AppColors.outline),
                                          borderRadius: AppRadius.lgAll,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.04),
                                              blurRadius: 10,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                    child: Text(
                                                  formattedDate,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: context.text.body
                                                      .copyWith(
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.textMuted,
                                                  ),
                                                )),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: (isSuccess
                                                            ? AppColors.success
                                                            : AppColors
                                                                .accentRed)
                                                        .withValues(alpha: 0.1),
                                                    borderRadius:
                                                        AppRadius.smAll,
                                                  ),
                                                  child: Text(
                                                    item.status,
                                                    style: context.text.small
                                                        .copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: isSuccess
                                                          ? AppColors.success
                                                          : AppColors.accentRed,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(10),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primary
                                                        .withValues(alpha: 0.1),
                                                    borderRadius:
                                                        AppRadius.mdAll,
                                                  ),
                                                  child: const Icon(
                                                    Icons.build_circle,
                                                    color: AppColors.primary,
                                                    size: 24,
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        '${item.serviceName}${item.serviceOption == null ? '' : ' • ${item.serviceOption}'} - ${item.vehicleName}',
                                                        style: context.text.body
                                                            .copyWith(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Plat ${item.vehiclePlat}',
                                                        style: context
                                                            .text.small
                                                            .copyWith(
                                                          color: AppColors
                                                              .textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                // Nominal besar mengecil, bukan
                                                // mendorong kartu meluap.
                                                Flexible(
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(
                                                      currencyFormat.format(
                                                          item.estimatedCost),
                                                      style: context
                                                          .text.bodyLarge
                                                          .copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      )),
                                );
                              })(),
                            ),
                          );
                        },
                      )),
            ),
          ],
        ),
      ),
    );
  }
}
