import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_semester/database/pembantu_database.dart';
import 'package:project_akhir_semester/model/komponen_hpp_model.dart';
import 'package:project_akhir_semester/model/produk_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late PembantuDatabase pembantuDb;

  setUp(() async {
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
    pembantuDb = PembantuDatabase.instansi;
  });

  tearDown(() async {
    await PembantuDatabase.resetDatabasePengujian();
  });

  test('membuat skema tabel dan seeder data awal dengan benar', () async {
    final daftarKategori = await pembantuDb.ambilSemuaKategori();
    final daftarProduk = await pembantuDb.ambilSemuaProduk();

    expect(daftarKategori.length, 5);
    expect(daftarProduk.length, 5);

    final kopi = await pembantuDb.cariProdukBerdasarkanSku('VIP-KOP-001');
    expect(kopi, isNotNull);
    expect(kopi!.namaProduk, contains('Kopi Arabika Gayo'));
  });

  test('menambah produk baru dan menyimpan komponen HPP secara atomik', () async {
    final waktu = DateTime.now().toIso8601String();
    final produkBaru = ProdukModel(
      kategoriId: 1,
      kodeSku: 'VIP-TEST-99',
      namaProduk: 'Sambal Roa Botol',
      deskripsi: 'Sambal khas pedas gurih',
      satuan: 'botol',
      stokSaatIni: 12,
      stokMinimum: 4,
      hargaBeliAwal: 18000,
      hargaHpp: 18000,
      hargaJual: 30000,
      tampilDiKatalog: true,
      dibuatPada: waktu,
      diperbaruiPada: waktu,
    );

    final idProduk = await pembantuDb.tambahProduk(produkBaru);
    expect(idProduk, greaterThan(0));

    await pembantuDb.simpanKomponenHppProduk(
      produkId: idProduk,
      daftarKomponen: [
        KomponenHppModel(
          produkId: idProduk,
          namaBiaya: 'Botol Kaca + Segel',
          jenisBiaya: 'VARIABEL',
          nominal: 4000,
          dibuatPada: waktu,
        ),
      ],
      hargaBeliAwal: 18000,
      hargaHppBaru: 22000,
      hargaJualBaru: 35000,
    );

    final produkTersimpan = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-TEST-99',
    );
    final komponen = await pembantuDb.ambilKomponenHppProduk(idProduk);

    expect(produkTersimpan!.hargaHpp, 22000);
    expect(produkTersimpan.hargaJual, 35000);
    expect(komponen.length, 1);
    expect(komponen.first.namaBiaya, 'Botol Kaca + Segel');
  });

  test('mencatat stok masuk/keluar dan menolak stok keluar melebihi saldo', () async {
    final kopiAwal = await pembantuDb.cariProdukBerdasarkanSku('VIP-KOP-001');
    final stokAwal = kopiAwal!.stokSaatIni;

    // 1. Stok masuk 5 unit
    await pembantuDb.catatMutasiStok(
      produkId: kopiAwal.id!,
      jenisTransaksi: 'MASUK',
      jumlah: 5,
      catatan: 'Restock tes',
    );

    var kopiSetelahMasuk = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-KOP-001',
    );
    expect(kopiSetelahMasuk!.stokSaatIni, stokAwal + 5);

    // 2. Stok keluar 3 unit -> estimasi laba = (68.000 - 46.500) * 3 = 64.500
    await pembantuDb.catatMutasiStok(
      produkId: kopiAwal.id!,
      jenisTransaksi: 'KELUAR',
      jumlah: 3,
      catatan: 'Terjual tes',
    );

    final kopiSetelahKeluar = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-KOP-001',
    );
    expect(kopiSetelahKeluar!.stokSaatIni, stokAwal + 2);

    final riwayat = await pembantuDb.ambilRiwayatStok(produkId: kopiAwal.id!);
    expect(riwayat.first.jenisTransaksi, 'KELUAR');
    expect(riwayat.first.estimasiLaba, 64500);

    // 3. Stok keluar melebihi saldo harus melempar Exception dan stok tetap aman
    await expectLater(
      () => pembantuDb.catatMutasiStok(
        produkId: kopiAwal.id!,
        jenisTransaksi: 'KELUAR',
        jumlah: 999,
        catatan: 'Melebihi stok',
      ),
      throwsException,
    );

    final kopiAkhir = await pembantuDb.cariProdukBerdasarkanSku('VIP-KOP-001');
    expect(kopiAkhir!.stokSaatIni, stokAwal + 2);
  });
}
