import 'package:flutter/material.dart';

/// Model data untuk mengelompokkan produk berdasarkan kategori usaha.
class KategoriModel {
  final int? id;
  final String namaKategori;
  final String namaIkon;
  final String dibuatPada;

  const KategoriModel({
    this.id,
    required this.namaKategori,
    required this.namaIkon,
    required this.dibuatPada,
  });

  /// Mengubah baris Map dari SQLite menjadi objek KategoriModel.
  factory KategoriModel.dariMap(Map<String, dynamic> peta) {
    return KategoriModel(
      id: peta['id'] as int?,
      namaKategori: (peta['nama_kategori'] ?? '') as String,
      namaIkon: (peta['nama_ikon'] ?? 'lainnya') as String,
      dibuatPada: (peta['dibuat_pada'] ?? '') as String,
    );
  }

  /// Mengubah objek KategoriModel menjadi Map untuk disimpan ke SQLite.
  Map<String, dynamic> keMap() {
    return {
      if (id != null) 'id': id,
      'nama_kategori': namaKategori,
      'nama_ikon': namaIkon,
      'dibuat_pada': dibuatPada,
    };
  }

  /// Mengambil ikon Material yang sesuai dengan nama ikon kategori.
  IconData get ikonData {
    switch (namaIkon) {
      case 'makanan':
        return Icons.bakery_dining_outlined;
      case 'minuman':
        return Icons.local_cafe_outlined;
      case 'fashion':
        return Icons.checkroom_outlined;
      case 'kerajinan':
        return Icons.handyman_outlined;
      case 'elektronik':
        return Icons.devices_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }
}
