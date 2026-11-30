/// Model rincian biaya tambahan penyusun Harga Pokok Penjualan (HPP).
class KomponenHppModel {
  final int? id;
  final int produkId;
  final String namaBiaya;
  final String jenisBiaya;
  final double nominal;
  final String dibuatPada;

  const KomponenHppModel({
    this.id,
    required this.produkId,
    required this.namaBiaya,
    required this.jenisBiaya,
    required this.nominal,
    required this.dibuatPada,
  });

  /// Mengubah baris Map SQLite menjadi objek KomponenHppModel.
  factory KomponenHppModel.dariMap(Map<String, dynamic> peta) {
    return KomponenHppModel(
      id: peta['id'] as int?,
      produkId: (peta['produk_id'] ?? 0) as int,
      namaBiaya: (peta['nama_biaya'] ?? '') as String,
      jenisBiaya: (peta['jenis_biaya'] ?? 'VARIABEL') as String,
      nominal: ((peta['nominal'] ?? 0) as num).toDouble(),
      dibuatPada: (peta['dibuat_pada'] ?? '') as String,
    );
  }

  /// Mengubah objek KomponenHppModel menjadi Map untuk SQLite.
  Map<String, dynamic> keMap() {
    return {
      if (id != null) 'id': id,
      'produk_id': produkId,
      'nama_biaya': namaBiaya,
      'jenis_biaya': jenisBiaya,
      'nominal': nominal,
      'dibuat_pada': dibuatPada,
    };
  }
}
