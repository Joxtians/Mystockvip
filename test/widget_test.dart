import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:project_akhir_semester/database/pembantu_database.dart';
import 'package:project_akhir_semester/konfigurasi/tema_aplikasi.dart';
import 'package:project_akhir_semester/layanan/layanan_inventaris.dart';
import 'package:project_akhir_semester/main.dart';
import 'package:project_akhir_semester/widget/logo_mystockvip.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;
  TemaAplikasi.gunakanGoogleFonts = false;

  testWidgets('Menampilkan 4 tab navigasi utama dan data dashboard MyStockVIP', (
    WidgetTester tester,
  ) async {
    late LayananInventaris layanan;

    // Jalankan inisialisasi SQLite FFI di luar FakeAsync milik testWidgets
    await tester.runAsync(() async {
      final dbMemori = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (db, versi) async {
            await PembantuDatabase.buatSkemaTabel(db);
            await PembantuDatabase.isiDataContohAwal(db);
          },
        ),
      );
      PembantuDatabase.aturDatabasePengujian(dbMemori);
      layanan = LayananInventaris();
      await layanan.muatSemuaData();
    });

    await tester.pumpWidget(
      AplikasiMyStockVip(layananPengujian: layanan, muatOtomatis: false),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LogoMyStockVip), findsOneWidget);
    expect(find.text('INVENTORY TRACKER'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Inventaris'), findsOneWidget);
    expect(find.text('Kalkulator'), findsOneWidget);
    expect(find.text('Katalog'), findsOneWidget);

    // Pastikan data seeder tampil di halaman Ringkasan
    expect(find.text('Nilai Aset Stok'), findsOneWidget);
    expect(find.text('5 SKU'), findsOneWidget);
    expect(find.text('Perlu Segera Restock'), findsOneWidget);

    // Pindah ke tab Inventaris dan pastikan produk seeder terlihat
    await tester.tap(find.text('Inventaris'));
    await tester.pumpAndSettle();
    expect(find.text('Inventaris Barang'), findsOneWidget);
    expect(find.text('Bubuk Matcha Latte 100g'), findsOneWidget);

    // Pindah ke tab Kalkulator dan Katalog
    await tester.tap(find.text('Kalkulator'));
    await tester.pumpAndSettle();
    expect(find.text('Kalkulator HPP & Laba'), findsOneWidget);

    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();
    expect(find.text('Katalog Produk'), findsOneWidget);

    await tester.runAsync(() => PembantuDatabase.resetDatabasePengujian());
  });
}
