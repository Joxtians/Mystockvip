import 'package:flutter/material.dart';

import '../konfigurasi/tema_aplikasi.dart';
import 'efek_tekan_halus.dart';

/// Kartu ringkasan indikator kinerja utama (KPI) untuk halaman dashboard Ringkasan.
class KartuRingkasanKpi extends StatelessWidget {
  final String judul;
  final String nilaiUtama;
  final String keterangan;
  final IconData ikon;
  final Color warnaAksen;
  final Color warnaLatarIkon;
  final VoidCallback? saatDitekan;

  const KartuRingkasanKpi({
    super.key,
    required this.judul,
    required this.nilaiUtama,
    required this.keterangan,
    required this.ikon,
    required this.warnaAksen,
    required this.warnaLatarIkon,
    this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    final kartu = Material(
      color: TemaAplikasi.permukaanKartu,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: saatDitekan,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TemaAplikasi.garisBatas),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.teksRedup,
                      ),
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: warnaLatarIkon,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(ikon, size: 18, color: warnaAksen),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                nilaiUtama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TemaAplikasi.gayaAngka(
                  ukuran: 18,
                  tebal: FontWeight.w800,
                  warna: TemaAplikasi.teksUtama,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                keterangan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: warnaAksen,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saatDitekan == null) {
      return kartu;
    }
    return EfekTekanHalus(child: kartu);
  }
}
