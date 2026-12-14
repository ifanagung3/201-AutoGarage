import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/garage_service.dart';
import '../../services/service_catalog_repository.dart';
import '../../widgets/app_fade_in.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_select_card.dart';
import '../../widgets/app_states.dart';

/// Seluruh layanan bengkel, dimuat dari assets/data/services.json.
class KatalogLayananScreen extends StatefulWidget {
  const KatalogLayananScreen({super.key, this.loadServices});

  /// Pengganti sumber data untuk pengujian; bawaannya membaca asset.
  final Future<List<GarageService>> Function()? loadServices;

  @override
  State<KatalogLayananScreen> createState() => _KatalogLayananScreenState();
}

class _KatalogLayananScreenState extends State<KatalogLayananScreen> {
  // Future dibuat sekali di initState, bukan di build, supaya data tidak
  // dimuat ulang setiap kali layar dibangun ulang.
  late Future<List<GarageService>> _servicesFuture;

  @override
  void initState() {
    super.initState();
    _servicesFuture = _load();
  }

  Future<List<GarageService>> _load() =>
      (widget.loadServices ?? ServiceCatalogRepository().load)();

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _servicesFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // Kegagalan ditampilkan oleh FutureBuilder.
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            'Katalog Layanan',
            style: context.text.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
          top: false,
          child: AppRefresh(
            onRefresh: _reload,
            builder: (_) => FutureBuilder<List<GarageService>>(
              future: _servicesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppSkeletonList(itemHeight: 104);
                }
                if (snapshot.hasError) {
                  return AppErrorState(
                    key: const ValueKey('katalog-error'),
                    title: 'Katalog gagal dimuat',
                    message: 'Data layanan tidak dapat dibaca. Coba lagi.',
                    onRetry: _reload,
                  );
                }

                final services = snapshot.data ?? const <GarageService>[];
                if (services.isEmpty) {
                  return const AppEmptyState(
                    key: ValueKey('katalog-empty'),
                    icon: Icons.build_outlined,
                    title: 'Belum Ada Layanan',
                    message: 'Layanan bengkel akan tampil di sini.',
                  );
                }

                return ListView.separated(
                  key: const ValueKey('katalog-list'),
                  padding: const EdgeInsets.all(16),
                  itemCount: services.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final service = services[index];
                    return AppFadeIn(
                      index: index,
                      child: AppSelectCard(
                        key: ValueKey('katalog-item-${service.id}'),
                        icon: service.icon,
                        title: service.name,
                        subtitle: service.description,
                        footer: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            service.priceLabel,
                            style: context.text.small.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentRed,
                            ),
                          ),
                        ),
                        selected: false,
                        onTap: () => context.pushNamed(
                          'serviceDetail',
                          extra: service,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
