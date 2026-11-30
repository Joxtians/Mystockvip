import 'package:path/path.dart' as jalur;
import 'package:sqflite/sqflite.dart';

import '../model/kategori_model.dart';
import '../model/komponen_hpp_model.dart';
import '../model/produk_model.dart';
import '../model/riwayat_stok_model.dart';

/// Kelas pembantu SQLite untuk mengelola skema, koneksi, dan transaksi lokal MyStockVIP.
class PembantuDatabase {
  static final PembantuDatabase instansi = PembantuDatabase._internal();
  static Database? _database;

  PembantuDatabase._internal();

  /// Mengatur instansi database khusus untuk pengujian unit/integrasi (in-memory).
  static void aturDatabasePengujian(Database dbPengujian) {
    _database = dbPengujian;
  }

  /// Menghapus referensi database yang tersimpan agar dapat diinisialisasi ulang saat tes.
  static Future<void> resetDatabasePengujian() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  /// Mengambil koneksi database aktif atau membukanya jika belum tersedia.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _inisialisasiDatabase();
    return _database!;
  }

  Future<Database> _inisialisasiDatabase() async {
    final direktoriDb = await getDatabasesPath();
    final lokasiFile = jalur.join(direktoriDb, 'mystockvip.db');

    return openDatabase(
      lokasiFile,
      version: 1,
      onConfigure: (db) async {
        // Mengaktifkan foreign key agar relasi antar tabel terjaga ketat
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, versi) async {
        await buatSkemaTabel(db);
        await isiDataContohAwal(db);
      },
    );
  }

  /// Membuat seluruh tabel SQLite beserta indeks pencarian (dipakai juga oleh unit test).
  static Future<void> buatSkemaTabel(Database db) async {
    await db.execute('''
      CREATE TABLE kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_kategori TEXT NOT NULL,
        nama_ikon TEXT NOT NULL DEFAULT 'lainnya',
        dibuat_pada TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kategori_id INTEGER NOT NULL,
        kode_sku TEXT NOT NULL UNIQUE,
        nama_produk TEXT NOT NULL,
        deskripsi TEXT NOT NULL DEFAULT '',
        satuan TEXT NOT NULL DEFAULT 'pcs',
        stok_saat_ini INTEGER NOT NULL DEFAULT 0,
        stok_minimum INTEGER NOT NULL DEFAULT 5,
        harga_beli_awal REAL NOT NULL DEFAULT 0,
        harga_hpp REAL NOT NULL DEFAULT 0,
        harga_jual REAL NOT NULL DEFAULT 0,
        path_foto TEXT,
        tampil_di_katalog INTEGER NOT NULL DEFAULT 1,
        dibuat_pada TEXT NOT NULL,
        diperbarui_pada TEXT NOT NULL,
        FOREIGN KEY (kategori_id) REFERENCES kategori (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE komponen_hpp (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produk_id INTEGER NOT NULL,
        nama_biaya TEXT NOT NULL,
        jenis_biaya TEXT NOT NULL DEFAULT 'VARIABEL',
        nominal REAL NOT NULL DEFAULT 0,
        dibuat_pada TEXT NOT NULL,
        FOREIGN KEY (produk_id) REFERENCES produk (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE riwayat_stok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produk_id INTEGER NOT NULL,
        jenis_transaksi TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        harga_satuan_saat_itu REAL NOT NULL DEFAULT 0,
        hpp_saat_itu REAL NOT NULL DEFAULT 0,
        total_nilai REAL NOT NULL DEFAULT 0,
        estimasi_laba REAL NOT NULL DEFAULT 0,
        catatan TEXT NOT NULL DEFAULT '',
        tanggal_transaksi TEXT NOT NULL,
        FOREIGN KEY (produk_id) REFERENCES produk (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_produk_nama ON produk (nama_produk)',
    );
    await db.execute(
      'CREATE INDEX idx_riwayat_tanggal ON riwayat_stok (tanggal_transaksi DESC)',
    );
  }

  /// Mengisi data kategori, produk UMKM, komponen HPP, dan riwayat awal untuk demo pertama kali.
  static Future<void> isiDataContohAwal(Database db) async {
    final waktuSekarang = DateTime.now().toIso8601String();
    final waktuKemarin = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String();

    // 1. Data kategori awal
    final idMakanan = await db.insert('kategori', {
      'nama_kategori': 'Makanan & Camilan',
      'nama_ikon': 'makanan',
      'dibuat_pada': waktuSekarang,
    });
    final idMinuman = await db.insert('kategori', {
      'nama_kategori': 'Minuman',
      'nama_ikon': 'minuman',
      'dibuat_pada': waktuSekarang,
    });
    final idFashion = await db.insert('kategori', {
      'nama_kategori': 'Fashion & Aksesoris',
      'nama_ikon': 'fashion',
      'dibuat_pada': waktuSekarang,
    });
    final idKerajinan = await db.insert('kategori', {
      'nama_kategori': 'Kerajinan',
      'nama_ikon': 'kerajinan',
      'dibuat_pada': waktuSekarang,
    });
    await db.insert('kategori', {
      'nama_kategori': 'Kebutuhan Harian',
      'nama_ikon': 'lainnya',
      'dibuat_pada': waktuSekarang,
    });

    // 2. Data produk UMKM contoh
    final idKopi = await db.insert('produk', {
      'kategori_id': idMinuman,
      'kode_sku': 'VIP-KOP-001',
      'nama_produk': 'Kopi Arabika Gayo 250g',
      'deskripsi': 'Biji kopi Arabika sangrai medium dengan aroma cokelat dan karamel.',
      'satuan': 'bungkus',
      'stok_saat_ini': 24,
      'stok_minimum': 8,
      'harga_beli_awal': 42000.0,
      'harga_hpp': 46500.0,
      'harga_jual': 68000.0,
      'path_foto': null,
      'tampil_di_katalog': 1,
      'dibuat_pada': waktuKemarin,
      'diperbarui_pada': waktuSekarang,
    });

    final idKeripik = await db.insert('produk', {
      'kategori_id': idMakanan,
      'kode_sku': 'VIP-KRP-002',
      'nama_produk': 'Keripik Pisang Cokelat Lumer',
      'deskripsi': 'Keripik pisang kepok renyah berbalut cokelat hitam premium.',
      'satuan': 'toples',
      'stok_saat_ini': 4,
      'stok_minimum': 10,
      'harga_beli_awal': 12500.0,
      'harga_hpp': 15000.0,
      'harga_jual': 24000.0,
      'path_foto': null,
      'tampil_di_katalog': 1,
      'dibuat_pada': waktuKemarin,
      'diperbarui_pada': waktuSekarang,
    });

    await db.insert('produk', {
      'kategori_id': idFashion,
      'kode_sku': 'VIP-TOT-003',
      'nama_produk': 'Tote Bag Kanvas Tebal',
      'deskripsi': 'Tas jinjing kanvas marsoto ukuran 35x40 cm dengan resleting.',
      'satuan': 'pcs',
      'stok_saat_ini': 16,
      'stok_minimum': 5,
      'harga_beli_awal': 28000.0,
      'harga_hpp': 31500.0,
      'harga_jual': 49000.0,
      'path_foto': null,
      'tampil_di_katalog': 1,
      'dibuat_pada': waktuKemarin,
      'diperbarui_pada': waktuSekarang,
    });

    await db.insert('produk', {
      'kategori_id': idKerajinan,
      'kode_sku': 'VIP-LIL-004',
      'nama_produk': 'Lilin Aromaterapi Lavender',
      'deskripsi': 'Lilin kedelai alami ukuran 120ml untuk relaksasi ruangan.',
      'satuan': 'gelas',
      'stok_saat_ini': 3,
      'stok_minimum': 6,
      'harga_beli_awal': 22000.0,
      'harga_hpp': 26000.0,
      'harga_jual': 42000.0,
      'path_foto': null,
      'tampil_di_katalog': 1,
      'dibuat_pada': waktuKemarin,
      'diperbarui_pada': waktuSekarang,
    });

    await db.insert('produk', {
      'kategori_id': idMinuman,
      'kode_sku': 'VIP-MTC-005',
      'nama_produk': 'Bubuk Matcha Latte 100g',
      'deskripsi': 'Bubuk teh hijau Jepang siap seduh tanpa pemanis tambahan.',
      'satuan': 'pouch',
      'stok_saat_ini': 18,
      'stok_minimum': 5,
      'harga_beli_awal': 32000.0,
      'harga_hpp': 35000.0,
      'harga_jual': 55000.0,
      'path_foto': null,
      'tampil_di_katalog': 1,
      'dibuat_pada': waktuKemarin,
      'diperbarui_pada': waktuSekarang,
    });

    // 3. Contoh rincian komponen HPP untuk produk Kopi & Keripik
    await db.insert('komponen_hpp', {
      'produk_id': idKopi,
      'nama_biaya': 'Kemasan Valve + Zipper',
      'jenis_biaya': 'VARIABEL',
      'nominal': 3000.0,
      'dibuat_pada': waktuKemarin,
    });
    await db.insert('komponen_hpp', {
      'produk_id': idKopi,
      'nama_biaya': 'Stiker Label Anti Air',
      'jenis_biaya': 'VARIABEL',
      'nominal': 1500.0,
      'dibuat_pada': waktuKemarin,
    });
    await db.insert('komponen_hpp', {
      'produk_id': idKeripik,
      'nama_biaya': 'Toples Silinder + Segel',
      'jenis_biaya': 'VARIABEL',
      'nominal': 2500.0,
      'dibuat_pada': waktuKemarin,
    });

    // 4. Contoh riwayat mutasi stok awal
    await db.insert('riwayat_stok', {
      'produk_id': idKopi,
      'jenis_transaksi': 'MASUK',
      'jumlah': 30,
      'harga_satuan_saat_itu': 68000.0,
      'hpp_saat_itu': 46500.0,
      'total_nilai': 1395000.0,
      'estimasi_laba': 0.0,
      'catatan': 'Stok awal masuk dari roastery',
      'tanggal_transaksi': waktuKemarin,
    });
    await db.insert('riwayat_stok', {
      'produk_id': idKopi,
      'jenis_transaksi': 'KELUAR',
      'jumlah': 6,
      'harga_satuan_saat_itu': 68000.0,
      'hpp_saat_itu': 46500.0,
      'total_nilai': 408000.0,
      'estimasi_laba': 129000.0,
      'catatan': 'Penjualan pelanggan tetap',
      'tanggal_transaksi': waktuSekarang,
    });
    await db.insert('riwayat_stok', {
      'produk_id': idKeripik,
      'jenis_transaksi': 'KELUAR',
      'jumlah': 8,
      'harga_satuan_saat_itu': 24000.0,
      'hpp_saat_itu': 15000.0,
      'total_nilai': 192000.0,
      'estimasi_laba': 72000.0,
      'catatan': 'Pesanan paket camilan sore',
      'tanggal_transaksi': waktuSekarang,
    });
  }

  // ==================== OPERASI KATEGORI ====================

  /// Mengambil seluruh kategori diurutkan berdasarkan nama.
  Future<List<KategoriModel>> ambilSemuaKategori() async {
    final db = await database;
    final hasil = await db.query('kategori', orderBy: 'nama_kategori ASC');
    return hasil.map((peta) => KategoriModel.dariMap(peta)).toList();
  }

  /// Menambahkan kategori baru dan mengembalikan ID hasil simpan.
  Future<int> tambahKategori(KategoriModel kategori) async {
    final db = await database;
    return db.insert('kategori', kategori.keMap());
  }

  // ==================== OPERASI PRODUK ====================

  /// Mengambil seluruh daftar produk beserta nama kategorinya.
  Future<List<ProdukModel>> ambilSemuaProduk() async {
    final db = await database;
    final hasil = await db.rawQuery('''
      SELECT produk.*, kategori.nama_kategori
      FROM produk
      INNER JOIN kategori ON kategori.id = produk.kategori_id
      ORDER BY produk.diperbarui_pada DESC, produk.id DESC
    ''');
    return hasil.map((peta) => ProdukModel.dariMap(peta)).toList();
  }

  /// Mencari satu produk berdasarkan kode SKU / barcode secara tepat.
  Future<ProdukModel?> cariProdukBerdasarkanSku(String kodeSku) async {
    final db = await database;
    final hasil = await db.rawQuery(
      '''
      SELECT produk.*, kategori.nama_kategori
      FROM produk
      INNER JOIN kategori ON kategori.id = produk.kategori_id
      WHERE LOWER(produk.kode_sku) = LOWER(?)
      LIMIT 1
      ''',
      [kodeSku.trim()],
    );

    if (hasil.isEmpty) {
      return null;
    }
    return ProdukModel.dariMap(hasil.first);
  }

  /// Menambahkan produk baru ke SQLite.
  Future<int> tambahProduk(ProdukModel produk) async {
    final db = await database;
    return db.insert('produk', produk.keMap());
  }

  /// Memperbarui data produk yang sudah ada.
  Future<int> perbaruiProduk(ProdukModel produk) async {
    final db = await database;
    return db.update(
      'produk',
      produk.keMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  /// Menghapus produk berdasarkan ID (komponen HPP & riwayat ikut terhapus otomatis).
  Future<int> hapusProduk(int id) async {
    final db = await database;
    return db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== OPERASI KOMPONEN HPP ====================

  /// Mengambil daftar rincian biaya HPP milik suatu produk.
  Future<List<KomponenHppModel>> ambilKomponenHppProduk(int produkId) async {
    final db = await database;
    final hasil = await db.query(
      'komponen_hpp',
      where: 'produk_id = ?',
      whereArgs: [produkId],
      orderBy: 'id ASC',
    );
    return hasil.map((peta) => KomponenHppModel.dariMap(peta)).toList();
  }

  /// Menyimpan rincian komponen HPP serta memperbarui HPP dan harga jual produk secara atomik.
  Future<void> simpanKomponenHppProduk({
    required int produkId,
    required List<KomponenHppModel> daftarKomponen,
    required double hargaBeliAwal,
    required double hargaHppBaru,
    required double hargaJualBaru,
  }) async {
    final db = await database;
    final waktuSekarang = DateTime.now().toIso8601String();

    await db.transaction((transaksi) async {
      await transaksi.delete(
        'komponen_hpp',
        where: 'produk_id = ?',
        whereArgs: [produkId],
      );

      for (final komponen in daftarKomponen) {
        await transaksi.insert('komponen_hpp', {
          'produk_id': produkId,
          'nama_biaya': komponen.namaBiaya,
          'jenis_biaya': komponen.jenisBiaya,
          'nominal': komponen.nominal,
          'dibuat_pada': waktuSekarang,
        });
      }

      await transaksi.update(
        'produk',
        {
          'harga_beli_awal': hargaBeliAwal,
          'harga_hpp': hargaHppBaru,
          'harga_jual': hargaJualBaru,
          'diperbarui_pada': waktuSekarang,
        },
        where: 'id = ?',
        whereArgs: [produkId],
      );
    });
  }

  // ==================== OPERASI MUTASI STOK & RIWAYAT ====================

  /// Mencatat transaksi stok masuk/keluar/penyesuaian dan memperbarui stok produk secara atomik.
  Future<void> catatMutasiStok({
    required int produkId,
    required String jenisTransaksi,
    required int jumlah,
    required String catatan,
  }) async {
    if (jenisTransaksi != 'PENYESUAIAN' && jumlah <= 0) {
      throw Exception('Jumlah barang harus lebih dari 0.');
    }
    if (jenisTransaksi == 'PENYESUAIAN' && jumlah < 0) {
      throw Exception('Jumlah stok penyesuaian tidak boleh negatif.');
    }

    final db = await database;
    final waktuSekarang = DateTime.now().toIso8601String();

    await db.transaction((transaksi) async {
      final daftarBaris = await transaksi.query(
        'produk',
        where: 'id = ?',
        whereArgs: [produkId],
        limit: 1,
      );

      if (daftarBaris.isEmpty) {
        throw Exception('Produk tidak ditemukan di database.');
      }

      final produk = ProdukModel.dariMap(daftarBaris.first);
      int stokBaru = produk.stokSaatIni;
      double totalNilai = 0;
      double estimasiLaba = 0;
      int jumlahMutasi = jumlah;

      if (jenisTransaksi == 'MASUK') {
        stokBaru = produk.stokSaatIni + jumlah;
        totalNilai = produk.hargaHpp * jumlah;
      } else if (jenisTransaksi == 'KELUAR') {
        if (jumlah > produk.stokSaatIni) {
          throw Exception(
            'Stok tidak mencukupi (tersedia ${produk.stokSaatIni} ${produk.satuan}).',
          );
        }
        stokBaru = produk.stokSaatIni - jumlah;
        totalNilai = produk.hargaJual * jumlah;
        estimasiLaba = (produk.hargaJual - produk.hargaHpp) * jumlah;
      } else if (jenisTransaksi == 'PENYESUAIAN') {
        stokBaru = jumlah;
        jumlahMutasi = (jumlah - produk.stokSaatIni).abs();
        totalNilai = produk.hargaHpp * jumlahMutasi;
      } else {
        throw Exception('Jenis transaksi tidak dikenali.');
      }

      await transaksi.update(
        'produk',
        {
          'stok_saat_ini': stokBaru,
          'diperbarui_pada': waktuSekarang,
        },
        where: 'id = ?',
        whereArgs: [produkId],
      );

      await transaksi.insert('riwayat_stok', {
        'produk_id': produkId,
        'jenis_transaksi': jenisTransaksi,
        'jumlah': jumlahMutasi,
        'harga_satuan_saat_itu': produk.hargaJual,
        'hpp_saat_itu': produk.hargaHpp,
        'total_nilai': totalNilai,
        'estimasi_laba': estimasiLaba,
        'catatan': catatan.trim(),
        'tanggal_transaksi': waktuSekarang,
      });
    });
  }

  /// Mengambil riwayat mutasi stok terbaru (opsional difilter per produk).
  Future<List<RiwayatStokModel>> ambilRiwayatStok({
    int? produkId,
    int batas = 100,
  }) async {
    final db = await database;
    final klausaWhere = produkId != null ? 'WHERE riwayat_stok.produk_id = ?' : '';
    final argumen = produkId != null ? [produkId, batas] : [batas];

    final hasil = await db.rawQuery('''
      SELECT riwayat_stok.*, produk.nama_produk, produk.kode_sku
      FROM riwayat_stok
      INNER JOIN produk ON produk.id = riwayat_stok.produk_id
      $klausaWhere
      ORDER BY riwayat_stok.tanggal_transaksi DESC, riwayat_stok.id DESC
      LIMIT ?
    ''', argumen);

    return hasil.map((peta) => RiwayatStokModel.dariMap(peta)).toList();
  }
}
