import 'package:flutter/widgets.dart';

/// Membuang [controllers] saat widget ini dilepas dari tree.
///
/// Dipakai untuk form di dialog/bottom sheet yang membuat controller di dalam
/// fungsi `show...`. Dibuang di `dispose()` (setelah animasi tutup selesai),
/// bukan saat `Future` dialog selesai, supaya TextField tidak memakai
/// controller yang sudah dibuang selama animasi keluar.
class AppControllerScope extends StatefulWidget {
  const AppControllerScope({
    super.key,
    required this.controllers,
    required this.child,
  });

  final List<ChangeNotifier> controllers;
  final Widget child;

  @override
  State<AppControllerScope> createState() => _AppControllerScopeState();
}

class _AppControllerScopeState extends State<AppControllerScope> {
  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
