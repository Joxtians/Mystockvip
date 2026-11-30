import 'package:flutter/material.dart';

/// Membuat rute perpindahan halaman dengan kombinasi efek pudar dan geser halus.
PageRoute<T> buatRuteTransisiHalus<T>(Widget halamanTujuan) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animasi, animasiSekunder) => halamanTujuan,
    transitionsBuilder: (context, animasi, animasiSekunder, anak) {
      final kurva = CurvedAnimation(
        parent: animasi,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      final animasiGeser = Tween<Offset>(
        begin: const Offset(0.06, 0),
        end: Offset.zero,
      ).animate(kurva);

      return FadeTransition(
        opacity: kurva,
        child: SlideTransition(
          position: animasiGeser,
          child: anak,
        ),
      );
    },
  );
}
