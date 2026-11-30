import 'package:flutter/foundation.dart';

import '../database/pembantu_database.dart';
import '../model/kategori_model.dart';
import '../model/komponen_hpp_model.dart';
import '../model/produk_model.dart';
import '../model/riwayat_stok_model.dart';

/// Pengelola state utama untuk inventaris barang, riwayat mutasi stok, dan ringkasan toko.
class LayananInventaris extends ChangeNotifier {
  final PembantuDatabase _pembantuDb;

  LayananInventaris({PembantuDatabase? pembantuDb})
      : _pembantuDb = pembantuDb ?? PembantuDatabase.instansi;

  List<KategoriModel> _daftarKategori = [];
  List<ProdukModel> _daftarProduk = [];
  List<RiwayatStokModel> _daftarRiwayat = [];

  bool _sedangMemuat = false;
  String? _pesanKesalahan;

  // Parameter penyaringan pada halaman Inventaris
  String _kataKunciPencarian = '';
  int? _kategoriTerpilihId;
  bool _hanyaStokMenipis = false;

  List<KategoriModel> get daftarKategori => _daftarKategori;
  List<ProdukModel> get daftarProduk => _daftarProduk;
  List<RiwayatStokModel> get daftarRiwayat => _daftarRiwayat;
  bool get sedangMemuat => _sedangMemuat;
  String? get pesanKesalahan => _pesanKesalahan;
  String get kataKunciPencarian => _kataKunciPencarian;
  int? get kategoriTerpilihId => _kategoriTerpilihId;
  bool get hanyaStokMenipis => _hanyaStokMenipis;

  // ==================== METRIK RINGKASAN DASHBOARD ====================

  /// Menghitung total nilai modal aset stok yang tersedia di gudang.
  double get totalNilaiAsetStok {
    double total = 0;
    for (final produk in _daftarProduk) {
      total += produk.totalNilaiAsetStok;
    }
    return total;
  }

  /// Menghitung akumulasi estimasi laba dari seluruh transaksi stok keluar.
  double get totalEstimasiLaba {
    double total = 0;
    for (final riwayat in _daftarRiwayat) {
      if (riwayat.jenisTransaksi == 'KELUAR') {
        total += riwayat.estimasiLaba;
      }
    }
    return total;
  }

  /// Menghitung jumlah seluruh SKU produk yang terdaftar.
  int get jumlahProdukAktif => _daftarProduk.length;

  /// Mengambil daftar produk yang stoknya habis atau menyentuh batas minimum.
  List<ProdukModel> get daftarProdukMenipis {
    return _daftarProduk.where((produk) {
      return produk.apakahStokHabis || produk.apakahStokMenipis;
    }).toList();
  }

  /// Mengambil daftar produk yang sesuai dengan filter pencarian & kategori saat ini.
  List<ProdukModel> get produkTersaring {
    final kataKunci = _kataKunciPencarian.trim().toLowerCase();

    return _daftarProduk.where((produk) {
      if (_kategoriTerpilihId != null &&
          produk.kategoriId != _kategoriTerpilihId) {
        return false;
      }

      if (_hanyaStokMenipis &&
          !produk.apakahStokHabis &&
          !produk.apakahStokMenipis) {
        return false;
      }

      if (kataKunci.isNotEmpty) {
        final cocokNama = produk.namaProduk.toLowerCase().contains(kataKunci);
        final cocokSku = produk.kodeSku.toLowerCase().contains(kataKunci);
        if (!cocokNama && !cocokSku) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  /// Mengambil produk yang ditandai tampil di katalog pelanggan.
  List<ProdukModel> get produkKatalog {
    return _daftarProduk.where((produk) => produk.tampilDiKatalog).toList();
  }

  // ==================== OPERASI PEMUATAN & PENYARINGAN ====================

  /// Memuat ulang seluruh data kategori, produk, dan riwayat dari SQLite.
  Future<void> muatSemuaData() async {
    _sedangMemuat = true;
    _pesanKesalahan = null;
    notifyListeners();

    try {
      _daftarKategori = await _pembantuDb.ambilSemuaKategori();
      _daftarProduk = await _pembantuDb.ambilSemuaProduk();
      _daftarRiwayat = await _pembantuDb.ambilRiwayatStok(batas: 100);
    } catch (kesalahan) {
      _pesanKesalahan = 'Gagal memuat data lokal: $kesalahan';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Memperbarui kata kunci pencarian inventaris.
  void aturKataKunci(String nilai) {
    _kataKunciPencarian = nilai;
    notifyListeners();
  }

  /// Memperbarui filter kategori terpilih (null berarti semua kategori).
  void aturFilterKategori(int? kategoriId) {
    _kategoriTerpilihId = kategoriId;
    notifyListeners();
  }

  /// Mengaktifkan atau menonaktifkan filter khusus stok menipis/habis.
  void aturFilterStokMenipis(bool aktif) {
    _hanyaStokMenipis = aktif;
    notifyListeners();
  }

  /// Mencari produk berdasarkan kode SKU/barcode di database lokal.
  Future<ProdukModel?> cariProdukLewatSku(String kodeSku) {
    return _pembantuDb.cariProdukBerdasarkanSku(kodeSku);
  }

  /// Mengambil rincian komponen HPP milik suatu produk.
  Future<List<KomponenHppModel>> ambilKomponenHpp(int produkId) {
    return _pembantuDb.ambilKomponenHppProduk(produkId);
  }

  /// Mengambil riwayat mutasi stok untuk satu produk tertentu.
  Future<List<RiwayatStokModel>> ambilRiwayatProduk(int produkId) {
    return _pembantuDb.ambilRiwayatStok(produkId: produkId, batas: 50);
  }

  // ==================== OPERASI CRUD PRODUK & KATEGORI ====================

  /// Menambahkan kategori baru ke database lalu menyegarkan state.
  Future<int> tambahKategori(String namaKategori, String namaIkon) async {
    final kategoriBaru = KategoriModel(
      namaKategori: namaKategori.trim(),
      namaIkon: namaIkon,
      dibuatPada: DateTime.now().toIso8601String(),
    );
    final idBaru = await _pembantuDb.tambahKategori(kategoriBaru);
    await muatSemuaData();
    return idBaru;
  }

  /// Menghapus kategori buatan pengguna dan menyetel ulang filter jika sedang dipilih.
  Future<void> hapusKategori(int kategoriId) async {
    if (_kategoriTerpilihId == kategoriId) {
      _kategoriTerpilihId = null;
    }
    await _pembantuDb.hapusKategori(kategoriId);
    await muatSemuaData();
  }

  /// Menghapus seluruh data inventaris, kategori, dan riwayat lokal secara menyeluruh.
  Future<void> resetSemuaData() async {
    _kataKunciPencarian = '';
    _kategoriTerpilihId = null;
    _hanyaStokMenipis = false;
    await _pembantuDb.resetSemuaData();
    await muatSemuaData();
  }

  /// Menambahkan produk baru dan langsung mencatat stok awal jika jumlah > 0.
  Future<int> tambahProduk(ProdukModel produk) async {
    final idBaru = await _pembantuDb.tambahProduk(produk);
    if (produk.stokSaatIni > 0) {
      // Catat stok awal ke riwayat tanpa menambah ulang angka stok produk
      final db = await _pembantuDb.database;
      await db.insert('riwayat_stok', {
        'produk_id': idBaru,
        'jenis_transaksi': 'MASUK',
        'jumlah': produk.stokSaatIni,
        'harga_satuan_saat_itu': produk.hargaJual,
        'hpp_saat_itu': produk.hargaHpp,
        'total_nilai': produk.hargaHpp * produk.stokSaatIni,
        'estimasi_laba': 0.0,
        'catatan': 'Stok awal produk baru',
        'tanggal_transaksi': DateTime.now().toIso8601String(),
      });
    }
    await muatSemuaData();
    return idBaru;
  }

  /// Memperbarui data produk yang sudah ada di database.
  Future<void> perbaruiProduk(ProdukModel produk) async {
    await _pembantuDb.perbaruiProduk(produk);
    await muatSemuaData();
  }

  /// Menghapus produk dari database lokal.
  Future<void> hapusProduk(int produkId) async {
    await _pembantuDb.hapusProduk(produkId);
    await muatSemuaData();
  }

  /// Mencatat mutasi stok (MASUK, KELUAR, PENYESUAIAN) lalu memperbarui tampilan.
  Future<void> prosesMutasiStok({
    required int produkId,
    required String jenisTransaksi,
    required int jumlah,
    required String catatan,
  }) async {
    await _pembantuDb.catatMutasiStok(
      produkId: produkId,
      jenisTransaksi: jenisTransaksi,
      jumlah: jumlah,
      catatan: catatan,
    );
    await muatSemuaData();
  }

  /// Menyimpan rincian komponen HPP dan harga jual baru dari kalkulator ke produk terpilih.
  Future<void> simpanHasilKalkulatorKeProduk({
    required int produkId,
    required List<KomponenHppModel> daftarKomponen,
    required double hargaBeliAwal,
    required double hargaHppBaru,
    required double hargaJualBaru,
  }) async {
    await _pembantuDb.simpanKomponenHppProduk(
      produkId: produkId,
      daftarKomponen: daftarKomponen,
      hargaBeliAwal: hargaBeliAwal,
      hargaHppBaru: hargaHppBaru,
      hargaJualBaru: hargaJualBaru,
    );
    await muatSemuaData();
  }
}
