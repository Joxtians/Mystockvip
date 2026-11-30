import 'package:flutter/material.dart';

import 'inventaris/halaman_inventaris.dart';
import 'kalkulator/halaman_kalkulator_hpp.dart';
import 'katalog/halaman_katalog.dart';
import 'ringkasan/halaman_ringkasan.dart';

/// Kerangka navigasi utama dengan 4 tab inti aplikasi MyStockVIP.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeksTabAktif = 0;

  void _pindahTab(int indeksBaru) {
    setState(() {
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

    return Scaffold(
      body: IndexedStack(
        index: _indeksTabAktif,
        children: daftarHalaman,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeksTabAktif,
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
