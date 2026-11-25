import 'package:flutter/material.dart';

class AdminDataError extends StatelessWidget {
  const AdminDataError({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 40, color: Colors.redAccent),
              SizedBox(height: 12),
              Text('Data admin gagal dimuat.', textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text(
                'Periksa koneksi dan hak akses akun, lalu buka ulang halaman ini.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}
