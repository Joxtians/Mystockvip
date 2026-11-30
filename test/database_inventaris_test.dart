import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_semester/database/pembantu_database.dart';
import 'package:project_akhir_semester/model/kategori_model.dart';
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
        },
      ),
    );
    PembantuDatabase.aturDatabasePengujian(dbMemori);
    pembantuDb = PembantuDatabase.instansi;
  });

  tearDown(() async {
    await PembantuDatabase.resetDatabasePengujian();
  });

  test('database baru dimulai dalam keadaan kosong 100% tanpa data dummy', () async {
    final daftarKategori = await pembantuDb.ambilSemuaKategori();
    final daftarProduk = await pembantuDb.ambilSemuaProduk();
    final daftarRiwayat = await pembantuDb.ambilRiwayatStok();

    expect(daftarKategori, isEmpty);
    expect(daftarProduk, isEmpty);
    expect(daftarRiwayat, isEmpty);
  });

  test('menambah produk tanpa kategori, menambah kategori, dan menyimpan HPP atomik', () async {
    final waktu = DateTime.now().toIso8601String();

    // 1. Produk dapat ditambahkan walau belum ada kategori sama sekali
    final idProduk = await pembantuDb.tambahProduk(
      ProdukModel(
        kategoriId: null,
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
      ),
    );
    expect(idProduk, greaterThan(0));

    // 2. Pengguna menambah kategori manual lalu menghapusnya -> produk tetap ada
    final idKategori = await pembantuDb.tambahKategori(
      KategoriModel(
        namaKategori: 'Makanan',
        namaIkon: 'makanan',
        dibuatPada: waktu,
      ),
    );
    final produkTersimpan = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-TEST-99',
    );
    expect(produkTersimpan, isNotNull);

    await pembantuDb.perbaruiProduk(
      produkTersimpan!.salinDengan(kategoriId: idKategori),
    );
    var produkBerkategori = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-TEST-99',
    );
    expect(produkBerkategori!.namaKategori, 'Makanan');

    await pembantuDb.hapusKategori(idKategori);
    produkBerkategori = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-TEST-99',
    );
    expect(produkBerkategori, isNotNull);
    expect(produkBerkategori!.kategoriId, isNull);

    // 3. Simpan komponen HPP atomik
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

    final produkAkhir = await pembantuDb.cariProdukBerdasarkanSku(
      'VIP-TEST-99',
    );
    final komponen = await pembantuDb.ambilKomponenHppProduk(idProduk);

    expect(produkAkhir!.hargaHpp, 22000);
    expect(produkAkhir.hargaJual, 35000);
    expect(komponen.length, 1);
    expect(komponen.first.namaBiaya, 'Botol Kaca + Segel');
  });

  test('mencatat stok masuk/keluar, menolak stok minus, dan resetSemuaData bersih', () async {
    final waktu = DateTime.now().toIso8601String();
    final idKopi = await pembantuDb.tambahProduk(
      ProdukModel(
        kodeSku: 'VIP-KOP-001',
        namaProduk: 'Kopi Gayo',
        deskripsi: 'Kemasan 250g',
        satuan: 'pcs',
        stokSaatIni: 10,
        stokMinimum: 3,
        hargaBeliAwal: 40000,
        hargaHpp: 46500,
        hargaJual: 68000,
        tampilDiKatalog: true,
        dibuatPada: waktu,
        diperbaruiPada: waktu,
      ),
    );

    await pembantuDb.catatMutasiStok(
      produkId: idKopi,
      jenisTransaksi: 'MASUK',
      jumlah: 5,
      catatan: 'Restock tes',
    );
    var kopi = await pembantuDb.cariProdukBerdasarkanSku('VIP-KOP-001');
    expect(kopi!.stokSaatIni, 15);

    // Stok keluar 3 unit -> estimasi laba = (68.000 - 46.500) * 3 = 64.500
    await pembantuDb.catatMutasiStok(
      produkId: idKopi,
      jenisTransaksi: 'KELUAR',
      jumlah: 3,
      catatan: 'Terjual tes',
    );
    kopi = await pembantuDb.cariProdukBerdasarkanSku('VIP-KOP-001');
    expect(kopi!.stokSaatIni, 12);

    final riwayat = await pembantuDb.ambilRiwayatStok(produkId: idKopi);
    expect(riwayat.first.jenisTransaksi, 'KELUAR');
    expect(riwayat.first.estimasiLaba, 64500);

    await expectLater(
      () => pembantuDb.catatMutasiStok(
        produkId: idKopi,
        jenisTransaksi: 'KELUAR',
        jumlah: 999,
        catatan: 'Melebihi stok',
      ),
      throwsException,
    );

    await pembantuDb.resetSemuaData();
    expect(await pembantuDb.ambilSemuaProduk(), isEmpty);
    expect(await pembantuDb.ambilRiwayatStok(), isEmpty);
  });
}
