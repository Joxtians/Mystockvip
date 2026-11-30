import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'halaman/halaman_splash.dart';
import 'halaman/halaman_utama.dart';
import 'konfigurasi/tema_aplikasi.dart';
import 'layanan/layanan_inventaris.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AplikasiMyStockVip());
}

/// Widget akar aplikasi MyStockVIP yang menyediakan state inventaris secara menyeluruh.
class AplikasiMyStockVip extends StatelessWidget {
  final LayananInventaris? layananPengujian;
  final bool muatOtomatis;
  final bool tampilkanSplash;

  const AplikasiMyStockVip({
    super.key,
    this.layananPengujian,
    this.muatOtomatis = true,
    this.tampilkanSplash = true,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LayananInventaris>(
      create: (_) {
        final layanan = layananPengujian ?? LayananInventaris();
        if (muatOtomatis) {
          layanan.muatSemuaData();
        }
        return layanan;
      },
      child: MaterialApp(
        title: 'MyStockVIP',
        debugShowCheckedModeBanner: false,
        theme: TemaAplikasi.buatTemaTerang(),
        home: tampilkanSplash ? const HalamanSplash() : const HalamanUtama(),
      ),
    );
  }
}
