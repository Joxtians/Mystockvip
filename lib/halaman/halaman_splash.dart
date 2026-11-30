import 'dart:async';

import 'package:flutter/material.dart';

import '../konfigurasi/tema_aplikasi.dart';
import '../widget/logo_mystockvip.dart';
import 'halaman_utama.dart';

/// Layar pembuka (Animated Splash Screen) saat aplikasi MyStockVIP pertama kali dibuka.
class HalamanSplash extends StatefulWidget {
  const HalamanSplash({super.key});

  @override
  State<HalamanSplash> createState() => _HalamanSplashState();
}

class _HalamanSplashState extends State<HalamanSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pengontrolAnimasi;
  late final Animation<double> _animasiSkalaLogo;
  late final Animation<double> _animasiOpasitasLogo;
  late final Animation<Offset> _animasiGeserTeks;
  late final Animation<double> _animasiOpasitasTeks;
  Timer? _penghitungWaktu;

  @override
  void initState() {
    super.initState();
    _pengontrolAnimasi = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _animasiSkalaLogo = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _pengontrolAnimasi,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _animasiOpasitasLogo = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _pengontrolAnimasi,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );

    _animasiGeserTeks = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _pengontrolAnimasi,
        curve: const Interval(0.30, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _animasiOpasitasTeks = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _pengontrolAnimasi,
        curve: const Interval(0.30, 0.85, curve: Curves.easeOut),
      ),
    );

    _pengontrolAnimasi.forward();

    // Pindah otomatis ke HalamanUtama setelah animasi pembuka selesai
    _penghitungWaktu = Timer(const Duration(milliseconds: 1350), _masukKeBeranda);
  }

  void _masukKeBeranda() {
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, animasi, animasiSekunder) => const HalamanUtama(),
        transitionsBuilder: (context, animasi, animasiSekunder, anak) {
          return FadeTransition(opacity: animasi, child: anak);
        },
      ),
    );
  }

  @override
  void dispose() {
    _penghitungWaktu?.cancel();
    _pengontrolAnimasi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaAplikasi.latarUtama,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _animasiOpasitasLogo,
              child: ScaleTransition(
                scale: _animasiSkalaLogo,
                child: const LogoMyStockVip(ukuran: 96),
              ),
            ),
            const SizedBox(height: 18),
            FadeTransition(
              opacity: _animasiOpasitasTeks,
              child: SlideTransition(
                position: _animasiGeserTeks,
                child: const Column(
                  children: [
                    WordmarkMyStockVip(
                      ukuranHuruf: 30,
                      tampilkanSubjudul: true,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Inventaris, HPP & Katalog Offline',
                      style: TextStyle(
                        fontSize: 13,
                        color: TemaAplikasi.teksRedup,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
