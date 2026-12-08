import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_typography.dart';

class BantuanScreen extends StatelessWidget {
  const BantuanScreen({super.key});

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('account');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _handleBack(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bantuan'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _handleBack(context),
          ),
        ),
        body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ExpansionTile(
                  title: Text('Bagaimana cara booking servis?',
                      style: context.text.body),
                  children: [
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                            'Pilih layanan → Pilih tanggal → Pilih waktu → Konfirmasi booking.',
                            style: context.text.body))
                  ],
                ),
                ExpansionTile(
                  title: Text('Bagaimana cara membatalkan booking?',
                      style: context.text.body),
                  children: [
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                            'Buka tab Status Servis lalu tekan "Batalkan Booking" selama status masih Menunggu. Jika kendaraan sudah masuk pengerjaan, silakan hubungi admin bengkel.',
                            style: context.text.body))
                  ],
                ),
              ],
            )),
      ),
    );
  }
}
