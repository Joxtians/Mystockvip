/// Model pencatatan riwayat mutasi stok barang masuk, keluar, dan penyesuaian.
class RiwayatStokModel {
  final int? id;
  final int produkId;
  final String? namaProduk;
  final String? kodeSku;
  final String jenisTransaksi;
  final int jumlah;
  final double hargaSatuanSaatItu;
  final double hppSaatItu;
  final double totalNilai;
  final double estimasiLaba;
  final String catatan;
  final String tanggalTransaksi;

  const RiwayatStokModel({
    this.id,
    required this.produkId,
    this.namaProduk,
    this.kodeSku,
    required this.jenisTransaksi,
    required this.jumlah,
    required this.hargaSatuanSaatItu,
    required this.hppSaatItu,
    required this.totalNilai,
    required this.estimasiLaba,
    required this.catatan,
    required this.tanggalTransaksi,
  });

  /// Mengubah baris Map SQLite menjadi objek RiwayatStokModel.
  factory RiwayatStokModel.dariMap(Map<String, dynamic> peta) {
    return RiwayatStokModel(
      id: peta['id'] as int?,
      produkId: (peta['produk_id'] ?? 0) as int,
      namaProduk: peta['nama_produk'] as String?,
      kodeSku: peta['kode_sku'] as String?,
      jenisTransaksi: (peta['jenis_transaksi'] ?? 'MASUK') as String,
      jumlah: (peta['jumlah'] ?? 0) as int,
      hargaSatuanSaatItu: ((peta['harga_satuan_saat_itu'] ?? 0) as num).toDouble(),
      hppSaatItu: ((peta['hpp_saat_itu'] ?? 0) as num).toDouble(),
      totalNilai: ((peta['total_nilai'] ?? 0) as num).toDouble(),
      estimasiLaba: ((peta['estimasi_laba'] ?? 0) as num).toDouble(),
      catatan: (peta['catatan'] ?? '') as String,
      tanggalTransaksi: (peta['tanggal_transaksi'] ?? '') as String,
    );
  }

  /// Mengubah objek RiwayatStokModel menjadi Map untuk disimpan ke SQLite.
  Map<String, dynamic> keMap() {
    return {
      if (id != null) 'id': id,
      'produk_id': produkId,
      'jenis_transaksi': jenisTransaksi,
      'jumlah': jumlah,
      'harga_satuan_saat_itu': hargaSatuanSaatItu,
      'hpp_saat_itu': hppSaatItu,
      'total_nilai': totalNilai,
      'estimasi_laba': estimasiLaba,
      'catatan': catatan,
      'tanggal_transaksi': tanggalTransaksi,
    };
  }
}
