import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'inventaris/halaman_inventaris.dart';
import 'kalkulator/halaman_kalkulator_hpp.dart';
import 'katalog/halaman_katalog.dart';
import 'ringkasan/halaman_ringkasan.dart';

/// Kerangka navigasi utama dengan 4 tab inti dan animasi transisi terarah.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeksTabAktif = 0;
  int _indeksSebelumnya = 0;

  void _pindahTab(int indeksBaru) {
    if (indeksBaru == _indeksTabAktif) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _indeksSebelumnya = _indeksTabAktif;
      _indeksTabAktif = indeksBaru;
    });
  }

  @override
  Widget build(BuildContext context) {
    final daftarHalaman = [
      HalamanRingkasan(saatPindahTab: _pindahTab),
      const HalamanInventaris(),
      const HalamanKalkulatorHpp(),
      const HalamanKatalog(),
    ];

    // Arah geser menyesuaikan urutan tab (ke kanan jika indeks bertambah, ke kiri jika mundur)
    final double arahGeser = _indeksTabAktif >= _indeksSebelumnya ? 1.0 : -1.0;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (anak, animasi) {
          final apakahHalamanMasuk =
              anak.key == ValueKey<int>(_indeksTabAktif);
          final offsetAwal = apakahHalamanMasuk
              ? Offset(arahGeser * 0.04, 0)
              : Offset(-arahGeser * 0.04, 0);

          return FadeTransition(
            opacity: animasi,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: offsetAwal,
                end: Offset.zero,
              ).animate(animasi),
              child: anak,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_indeksTabAktif),
          child: daftarHalaman[_indeksTabAktif],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeksTabAktif,
        animationDuration: const Duration(milliseconds: 300),
        onDestinationSelected: _pindahTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventaris',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Kalkulator',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Katalog',
          ),
        ],
      ),
    );
  }
}
