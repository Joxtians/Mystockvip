/// Model data utama untuk produk inventaris, HPP, dan katalog penjualan.
class ProdukModel {
  final int? id;
  final int? kategoriId;
  final String? namaKategori;
  final String kodeSku;
  final String namaProduk;
  final String deskripsi;
  final String satuan;
  final int stokSaatIni;
  final int stokMinimum;
  final double hargaBeliAwal;
  final double hargaHpp;
  final double hargaJual;
  final String? pathFoto;
  final bool tampilDiKatalog;
  final String dibuatPada;
  final String diperbaruiPada;

  const ProdukModel({
    this.id,
    this.kategoriId,
    this.namaKategori,
    required this.kodeSku,
    required this.namaProduk,
    required this.deskripsi,
    required this.satuan,
    required this.stokSaatIni,
    required this.stokMinimum,
    required this.hargaBeliAwal,
    required this.hargaHpp,
    required this.hargaJual,
    this.pathFoto,
    required this.tampilDiKatalog,
    required this.dibuatPada,
    required this.diperbaruiPada,
  });

  /// Mengubah baris Map hasil query SQLite menjadi objek ProdukModel.
  factory ProdukModel.dariMap(Map<String, dynamic> peta) {
    return ProdukModel(
      id: peta['id'] as int?,
      kategoriId: peta['kategori_id'] as int?,
      namaKategori: peta['nama_kategori'] as String?,
      kodeSku: (peta['kode_sku'] ?? '') as String,
      namaProduk: (peta['nama_produk'] ?? '') as String,
      deskripsi: (peta['deskripsi'] ?? '') as String,
      satuan: (peta['satuan'] ?? 'pcs') as String,
      stokSaatIni: (peta['stok_saat_ini'] ?? 0) as int,
      stokMinimum: (peta['stok_minimum'] ?? 5) as int,
      hargaBeliAwal: ((peta['harga_beli_awal'] ?? 0) as num).toDouble(),
      hargaHpp: ((peta['harga_hpp'] ?? 0) as num).toDouble(),
      hargaJual: ((peta['harga_jual'] ?? 0) as num).toDouble(),
      pathFoto: peta['path_foto'] as String?,
      tampilDiKatalog: ((peta['tampil_di_katalog'] ?? 1) as int) == 1,
      dibuatPada: (peta['dibuat_pada'] ?? '') as String,
      diperbaruiPada: (peta['diperbarui_pada'] ?? '') as String,
    );
  }

  /// Mengubah objek ProdukModel menjadi Map untuk disimpan ke SQLite.
  Map<String, dynamic> keMap() {
    return {
      if (id != null) 'id': id,
      'kategori_id': kategoriId,
      'kode_sku': kodeSku,
      'nama_produk': namaProduk,
      'deskripsi': deskripsi,
      'satuan': satuan,
      'stok_saat_ini': stokSaatIni,
      'stok_minimum': stokMinimum,
      'harga_beli_awal': hargaBeliAwal,
      'harga_hpp': hargaHpp,
      'harga_jual': hargaJual,
      'path_foto': pathFoto,
      'tampil_di_katalog': tampilDiKatalog ? 1 : 0,
      'dibuat_pada': dibuatPada,
      'diperbarui_pada': diperbaruiPada,
    };
  }

  /// Menghitung selisih laba bersih per unit produk.
  double get labaPerUnit => hargaJual - hargaHpp;

  /// Menghitung persentase margin keuntungan terhadap harga jual.
  double get persenMargin {
    if (hargaJual <= 0) {
      return 0;
    }
    return ((hargaJual - hargaHpp) / hargaJual) * 100;
  }

  /// Menghitung persentase markup keuntungan terhadap total HPP.
  double get persenMarkup {
    if (hargaHpp <= 0) {
      return 0;
    }
    return ((hargaJual - hargaHpp) / hargaHpp) * 100;
  }

  /// Menandai apakah stok barang sudah kosong.
  bool get apakahStokHabis => stokSaatIni <= 0;

  /// Menandai apakah stok masih ada tetapi sudah menyentuh batas minimum.
  bool get apakahStokMenipis => stokSaatIni > 0 && stokSaatIni <= stokMinimum;

  /// Menghitung total nilai modal aset stok yang tersimpan di gudang.
  double get totalNilaiAsetStok => stokSaatIni * hargaHpp;

  /// Membuat salinan objek ProdukModel dengan sebagian nilai yang diperbarui.
  ProdukModel salinDengan({
    int? id,
    int? kategoriId,
    bool hapusKategori = false,
    String? namaKategori,
    String? kodeSku,
    String? namaProduk,
    String? deskripsi,
    String? satuan,
    int? stokSaatIni,
    int? stokMinimum,
    double? hargaBeliAwal,
    double? hargaHpp,
    double? hargaJual,
    String? pathFoto,
    bool hapusFoto = false,
    bool? tampilDiKatalog,
    String? dibuatPada,
    String? diperbaruiPada,
  }) {
    return ProdukModel(
      id: id ?? this.id,
      kategoriId: hapusKategori ? null : (kategoriId ?? this.kategoriId),
      namaKategori: hapusKategori ? null : (namaKategori ?? this.namaKategori),
      kodeSku: kodeSku ?? this.kodeSku,
      namaProduk: namaProduk ?? this.namaProduk,
      deskripsi: deskripsi ?? this.deskripsi,
      satuan: satuan ?? this.satuan,
      stokSaatIni: stokSaatIni ?? this.stokSaatIni,
      stokMinimum: stokMinimum ?? this.stokMinimum,
      hargaBeliAwal: hargaBeliAwal ?? this.hargaBeliAwal,
      hargaHpp: hargaHpp ?? this.hargaHpp,
      hargaJual: hargaJual ?? this.hargaJual,
      pathFoto: hapusFoto ? null : (pathFoto ?? this.pathFoto),
      tampilDiKatalog: tampilDiKatalog ?? this.tampilDiKatalog,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
    );
  }
}
