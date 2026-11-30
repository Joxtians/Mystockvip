import 'package:flutter/material.dart';

import '../konfigurasi/tema_aplikasi.dart';

/// Ikon logo resmi MyStockVIP berupa huruf M tersusun dari blok stok dengan aksen emas VIP.
class LogoMyStockVip extends StatelessWidget {
  final double ukuran;
  final double? radiusSudut;

  const LogoMyStockVip({
    super.key,
    this.ukuran = 38,
    this.radiusSudut,
  });

  @override
  Widget build(BuildContext context) {
    final radius = radiusSudut ?? (ukuran * (64 / 240));
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: CustomPaint(
          painter: _PelukisIkonMyStockVip(),
        ),
      ),
    );
  }
}

class _PelukisIkonMyStockVip extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final skala = size.width / 240.0;

    // Latar belakang biru navy merek
    final kuasLatar = Paint()..color = TemaAplikasi.navyMerek;
    canvas.drawRect(Offset.zero & size, kuasLatar);

    final kuasPutih = Paint()..color = Colors.white;
    final kuasEmas = Paint()..color = TemaAplikasi.emasVip;

    // Koordinat 10 blok putih pembentuk huruf M (dipusatkan vertikal pada kanvas 240x240)
    const daftarBlokPutih = <Offset>[
      Offset(34, 52),
      Offset(178, 52),
      Offset(34, 88),
      Offset(70, 88),
      Offset(142, 88),
      Offset(178, 88),
      Offset(34, 124),
      Offset(178, 124),
      Offset(34, 160),
      Offset(178, 160),
    ];

    for (final posisi in daftarBlokPutih) {
      final kotak = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          posisi.dx * skala,
          posisi.dy * skala,
          28 * skala,
          28 * skala,
        ),
        Radius.circular(8 * skala),
      );
      canvas.drawRRect(kotak, kuasPutih);
    }

    // Satu blok emas VIP di bagian tengah
    final kotakEmas = RRect.fromRectAndRadius(
      Rect.fromLTWH(106 * skala, 124 * skala, 28 * skala, 28 * skala),
      Radius.circular(8 * skala),
    );
    canvas.drawRRect(kotakEmas, kuasEmas);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tulisan merek "mystockvip" beserta subjudul opsional "INVENTORY TRACKER".
class WordmarkMyStockVip extends StatelessWidget {
  final double ukuranHuruf;
  final bool tampilkanSubjudul;

  const WordmarkMyStockVip({
    super.key,
    this.ukuranHuruf = 21,
    this.tampilkanSubjudul = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: TemaAplikasi.gunakanGoogleFonts ? null : 'Roboto',
              fontSize: ukuranHuruf,
              height: 1.05,
              letterSpacing: -0.6,
            ),
            children: const [
              TextSpan(
                text: 'mystock',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.navyMerek,
                ),
              ),
              TextSpan(
                text: 'vip',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: TemaAplikasi.emasTeks,
                ),
              ),
            ],
          ),
        ),
        if (tampilkanSubjudul) ...[
          const SizedBox(height: 2),
          const Text(
            'INVENTORY TRACKER',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
              color: TemaAplikasi.teksSubjudulMerek,
            ),
          ),
        ],
      ],
    );
  }
}
