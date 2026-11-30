import 'package:flutter/material.dart';

import '../konfigurasi/tema_aplikasi.dart';
import '../model/produk_model.dart';

/// Lencana status stok barang (Tersedia, Stok Menipis, atau Habis) dengan kontras tinggi.
class LencanaStatusStok extends StatelessWidget {
  final ProdukModel produk;
  final bool tampilkanJumlah;

  const LencanaStatusStok({
    super.key,
    required this.produk,
    this.tampilkanJumlah = true,
  });

  @override
  Widget build(BuildContext context) {
    final Color warnaLatar;
    final Color warnaTeks;
    final String labelStatus;

    if (produk.apakahStokHabis) {
      warnaLatar = TemaAplikasi.merahLembut;
      warnaTeks = TemaAplikasi.bahayaMerah;
      labelStatus = 'Stok Habis';
    } else if (produk.apakahStokMenipis) {
      warnaLatar = TemaAplikasi.amberLembut;
      warnaTeks = const Color(0xFF92400E);
      labelStatus = tampilkanJumlah
          ? 'Sisa ${produk.stokSaatIni} ${produk.satuan}'
          : 'Stok Terbatas';
    } else {
      warnaLatar = TemaAplikasi.hijauLembut;
      warnaTeks = TemaAplikasi.primerHijau;
      labelStatus = tampilkanJumlah
          ? '${produk.stokSaatIni} ${produk.satuan}'
          : 'Tersedia';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        labelStatus,
        style: TemaAplikasi.gayaAngka(
          ukuran: 11.5,
          tebal: FontWeight.w700,
          warna: warnaTeks,
        ),
      ),
    );
  }
}
