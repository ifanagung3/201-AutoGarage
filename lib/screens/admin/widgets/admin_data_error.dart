import 'package:flutter/material.dart';
import '../../../widgets/app_states.dart';

class AdminDataError extends StatelessWidget {
  const AdminDataError({super.key});

  @override
  Widget build(BuildContext context) => const AppErrorState(
        title: 'Data admin gagal dimuat.',
        message:
            'Periksa koneksi dan hak akses akun, lalu buka ulang halaman ini.',
      );
}
