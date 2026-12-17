import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:project_akhir_semester/database/pembantu_database.dart';
import 'package:project_akhir_semester/halaman/inventaris/halaman_inventaris.dart';
import 'package:project_akhir_semester/halaman/inventaris/halaman_mutasi_stok_qr.dart';
import 'package:project_akhir_semester/konfigurasi/tema_aplikasi.dart';
import 'package:project_akhir_semester/layanan/layanan_inventaris.dart';
import 'package:project_akhir_semester/model/produk_model.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({LayananInventaris layanan, int produkId})> _siapkanDataPengujian(
  WidgetTester tester, {
  int stokAwal = 10,
}) async {
  late LayananInventaris layanan;
  late int produkId;

  await tester.runAsync(() async {
    await PembantuDatabase.resetDatabasePengujian();
    final dbMemori = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, versi) async {
          await PembantuDatabase.buatSkemaTabel(db);
        },
      ),
    );
    PembantuDatabase.aturDatabasePengujian(dbMemori);
    layanan = LayananInventaris();
    final waktu = DateTime.now().toIso8601String();
    produkId = await layanan.tambahProduk(
      ProdukModel(
        kodeSku: 'VIP-KOP-001',
        namaProduk: 'Kopi Arabika 250gr',
        deskripsi: 'Biji kopi pilihan',
        satuan: 'pcs',
        stokSaatIni: stokAwal,
        stokMinimum: 3,
        hargaBeliAwal: 35000,
        hargaHpp: 40000,
        hargaJual: 65000,
        tampilDiKatalog: true,
        dibuatPada: waktu,
        diperbaruiPada: waktu,
      ),
    );
  });

  return (layanan: layanan, produkId: produkId);
}

Widget _bungkusHalaman(LayananInventaris layanan, Widget halaman) {
  return ChangeNotifierProvider<LayananInventaris>.value(
    value: layanan,
    child: MaterialApp(
      theme: TemaAplikasi.buatTemaTerang(),
      home: halaman,
    ),
  );
}

Future<void> _tungguTransaksiSqlSelesai(
  WidgetTester tester,
  String teksTarget,
) async {
  await tester.pump();
  for (int i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (find.text(teksTarget).evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;
  TemaAplikasi.gunakanGoogleFonts = false;

  testWidgets(
    'HalamanMutasiStokQr mode MASUK menghitung total stok otomatis dan menyimpan mutasi',
    (WidgetTester tester) async {
      final data = await _siapkanDataPengujian(tester, stokAwal: 10);
      String? hasilPop;

      await tester.pumpWidget(
        _bungkusHalaman(
          data.layanan,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    hasilPop = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (_) => HalamanMutasiStokQr(
                          produkId: data.produkId,
                          jenisTransaksi: 'MASUK',
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Mutasi'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Mutasi'));
      await tester.pumpAndSettle();

      // Default jumlah = 1, sehingga Total Stok Baru awal = 11 pcs
      expect(find.text('Kopi Arabika 250gr'), findsOneWidget);
      expect(find.text('10 pcs'), findsNWidgets(2));
      expect(find.text('11 pcs'), findsOneWidget);

      // Ketuk chip +5 -> jumlah menjadi 6, Total Stok Baru otomatis menjadi 16 pcs
      await tester.tap(find.text('+5'));
      await tester.pumpAndSettle();
      expect(find.text('6 pcs'), findsOneWidget);
      expect(find.text('16 pcs'), findsOneWidget);

      // Tekan tombol utama Terima Stok Masuk
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final tombolTerima = find.widgetWithText(
        FilledButton,
        'Terima Stok Masuk',
      );
      await tester.tap(tombolTerima);
      await _tungguTransaksiSqlSelesai(tester, 'Stok Masuk Diterima');

      // Muncul bottom sheet konfirmasi dengan opsi Scan QR Lagi & Selesai
      expect(find.text('Stok Masuk Diterima'), findsOneWidget);
      expect(find.text('16 pcs'), findsWidgets);
      expect(find.text('Scan QR Lagi'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);

      // Verifikasi stok & riwayat di SQLite
      await tester.runAsync(() async {
        final produk = await data.layanan.cariProdukLewatSku('VIP-KOP-001');
        expect(produk!.stokSaatIni, 16);
        final riwayat = await data.layanan.ambilRiwayatProduk(data.produkId);
        expect(riwayat.first.jenisTransaksi, 'MASUK');
        expect(riwayat.first.jumlah, 6);
      });

      // Pilih Scan QR Lagi -> halaman tertutup dengan hasil 'scan_lagi'
      await tester.tap(find.text('Scan QR Lagi'));
      await tester.pumpAndSettle();
      expect(hasilPop, 'scan_lagi');

      await tester.runAsync(() => PembantuDatabase.resetDatabasePengujian());
    },
  );

  testWidgets(
    'HalamanMutasiStokQr mode KELUAR menolak jumlah berlebih dan menyimpan stok keluar valid',
    (WidgetTester tester) async {
      final data = await _siapkanDataPengujian(tester, stokAwal: 10);

      await tester.pumpWidget(
        _bungkusHalaman(
          data.layanan,
          HalamanMutasiStokQr(
            produkId: data.produkId,
            jenisTransaksi: 'KELUAR',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sisa Stok'), findsOneWidget);
      expect(find.text('Estimasi Laba Penjualan'), findsOneWidget);

      // Masukkan jumlah melebihi stok tersedia (99 > 10)
      await tester.enterText(find.byType(TextFormField).first, '99');
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final tombolKeluar = find.widgetWithText(
        FilledButton,
        'Catat Stok Keluar',
      );
      await tester.tap(tombolKeluar);
      await tester.pumpAndSettle();

      expect(find.text('Melebihi stok (10 pcs)'), findsOneWidget);

      // Masukkan jumlah valid = 3 -> stok tersisa 7 pcs
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '3');
      await tester.pumpAndSettle();
      expect(find.text('7 pcs'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(tombolKeluar);
      await _tungguTransaksiSqlSelesai(tester, 'Stok Keluar Tercatat');

      expect(find.text('Stok Keluar Tercatat'), findsOneWidget);

      await tester.runAsync(() async {
        final produk = await data.layanan.cariProdukLewatSku('VIP-KOP-001');
        expect(produk!.stokSaatIni, 7);
        final riwayat = await data.layanan.ambilRiwayatProduk(data.produkId);
        expect(riwayat.first.jenisTransaksi, 'KELUAR');
        expect(riwayat.first.jumlah, 3);
      });

      await tester.runAsync(() => PembantuDatabase.resetDatabasePengujian());
    },
  );

  testWidgets(
    'Tombol Scan QR di HalamanInventaris menampilkan pilihan mode Masuk dan Keluar',
    (WidgetTester tester) async {
      final data = await _siapkanDataPengujian(tester, stokAwal: 5);

      await tester.pumpWidget(
        _bungkusHalaman(data.layanan, const HalamanInventaris()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Mode Scan QR'), findsOneWidget);
      expect(find.text('Scan Terima Stok Masuk'), findsOneWidget);
      expect(find.text('Scan Catat Stok Keluar'), findsOneWidget);

      await tester.runAsync(() => PembantuDatabase.resetDatabasePengujian());
    },
  );
}
