import 'package:flutter/widgets.dart';

/// Batas lebar layar. Di bawahnya Admin memakai tata letak HP.
class AppBreakpoints {
  /// Lebar jendela minimum untuk sidebar dan dashboard lebar.
  static const double adminWide = 900;

  /// Lebar isi minimum untuk tabel booking dengan semua kolomnya.
  static const double adminTable = 1000;

  static bool isAdminWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= adminWide;
}
