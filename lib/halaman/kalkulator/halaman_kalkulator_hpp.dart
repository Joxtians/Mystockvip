import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../layanan/layanan_kalkulator_hpp.dart';
import '../../model/komponen_hpp_model.dart';
import '../../model/produk_model.dart';

/// Halaman interaktif Kalkulator HPP, Margin Laba, dan Rekomendasi Harga Jual.
class HalamanKalkulatorHpp extends StatefulWidget {
  const HalamanKalkulatorHpp({super.key});

  @override
  State<HalamanKalkulatorHpp> createState() => _HalamanKalkulatorHppState();
}

class _HalamanKalkulatorHppState extends State<HalamanKalkulatorHpp> {
  final TextEditingController _pengontrolHargaModal = TextEditingController(
    text: '25000',
  );
  final TextEditingController _pengontrolHargaJualManual =
      TextEditingController(text: '40000');

  ProdukModel? _produkTerpilih;
  bool _modeTargetMargin = true;
  double _targetMarginPersen = 30.0;
  bool _sedangMenyimpan = false;

  // Daftar baris komponen biaya tambahan yang bisa ditambah/dihapus dinamis
  final List<_ItemBiayaInput> _daftarBiaya = [
    _ItemBiayaInput(nama: 'Kemasan & Label', nominal: '2500'),
    _ItemBiayaInput(nama: 'Ongkir Bahan / Admin', nominal: '1500'),
  ];

  @override
  void dispose() {
    _pengontrolHargaModal.dispose();
    _pengontrolHargaJualManual.dispose();
    for (final item in _daftarBiaya) {
      item.buang();
    }
    super.dispose();
  }

  Future<void> _pilihProduk(ProdukModel? produk) async {
    for (final item in _daftarBiaya) {
      item.buang();
    }
    _daftarBiaya.clear();

    if (produk == null) {
      setState(() {
        _produkTerpilih = null;
        _pengontrolHargaModal.text = '25000';
        _pengontrolHargaJualManual.text = '40000';
        _daftarBiaya.add(_ItemBiayaInput(nama: 'Kemasan', nominal: '2000'));
      });
      return;
    }

    final layanan = context.read<LayananInventaris>();
    final komponenTersimpan = await layanan.ambilKomponenHpp(produk.id!);

    if (!mounted) {
      return;
    }

    setState(() {
      _produkTerpilih = produk;
      _pengontrolHargaModal.text = produk.hargaBeliAwal.toStringAsFixed(0);
      _pengontrolHargaJualManual.text = produk.hargaJual.toStringAsFixed(0);
      _targetMarginPersen = produk.persenMargin.clamp(5.0, 80.0);

      for (final komponen in komponenTersimpan) {
        _daftarBiaya.add(
          _ItemBiayaInput(
            nama: komponen.namaBiaya,
            nominal: komponen.nominal.toStringAsFixed(0),
            jenisBiaya: komponen.jenisBiaya,
          ),
        );
      }
    });
  }

  List<KomponenHppModel> _kumpulkanKomponenModel() {
    final waktu = DateTime.now().toIso8601String();
    final hasil = <KomponenHppModel>[];

    for (final item in _daftarBiaya) {
      final nama = item.pengontrolNama.text.trim();
      final nominal = double.tryParse(item.pengontrolNominal.text.trim()) ?? 0;
      if (nama.isNotEmpty || nominal > 0) {
        hasil.add(
          KomponenHppModel(
            produkId: _produkTerpilih?.id ?? 0,
            namaBiaya: nama.isEmpty ? 'Biaya Tambahan' : nama,
            jenisBiaya: item.jenisBiaya,
            nominal: nominal,
            dibuatPada: waktu,
          ),
        );
      }
    }
    return hasil;
  }

  HasilKalkulasiHpp _hitungHasilSaatIni() {
    final hargaModal =
        double.tryParse(_pengontrolHargaModal.text.trim()) ?? 0;
    final komponen = _kumpulkanKomponenModel();

    if (_modeTargetMargin) {
      return LayananKalkulatorHpp.hitungDariTargetMargin(
        hargaBeliAwal: hargaModal,
        daftarBiaya: komponen,
        targetMarginPersen: _targetMarginPersen,
      );
    }

    final hargaJualManual =
        double.tryParse(_pengontrolHargaJualManual.text.trim()) ?? 0;
    return LayananKalkulatorHpp.hitungDariHargaJual(
      hargaBeliAwal: hargaModal,
      daftarBiaya: komponen,
      hargaJual: hargaJualManual,
    );
  }

  Future<void> _terapkanKeProdukTerpilih(HasilKalkulasiHpp hasil) async {
    if (_produkTerpilih == null || _produkTerpilih!.id == null) {
      return;
    }

    setState(() => _sedangMenyimpan = true);

    try {
      final layanan = context.read<LayananInventaris>();
      await layanan.simpanHasilKalkulatorKeProduk(
        produkId: _produkTerpilih!.id!,
        daftarKomponen: _kumpulkanKomponenModel(),
        hargaBeliAwal: hasil.hargaBeliAwal,
        hargaHppBaru: hasil.totalHpp,
        hargaJualBaru: hasil.hargaJual,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'HPP & harga jual "${_produkTerpilih!.namaProduk}" berhasil diperbarui!',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sedangMenyimpan = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftarProduk = context.watch<LayananInventaris>().daftarProduk;
    final hasil = _hitungHasilSaatIni();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalkulator HPP & Laba'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Pemilih produk target (opsional)
          DropdownButtonFormField<int?>(
            initialValue: _produkTerpilih?.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Terapkan ke Produk (Opsional)',
              prefixIcon: Icon(Icons.inventory_2_outlined),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Simulasi / Hitung Bebas'),
              ),
              for (final produk in daftarProduk)
                DropdownMenuItem<int?>(
                  value: produk.id,
                  child: Text(
                    '${produk.namaProduk} (${produk.kodeSku})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (idDipilih) {
              if (idDipilih == null) {
                _pilihProduk(null);
                return;
              }
              final produkCocok = daftarProduk.firstWhere(
                (p) => p.id == idDipilih,
              );
              _pilihProduk(produkCocok);
            },
          ),
          const SizedBox(height: 16),

          // Input Harga Beli / Bahan Baku Awal
          TextFormField(
            controller: _pengontrolHargaModal,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Harga Beli / Bahan Baku per Unit',
              prefixText: 'Rp ',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 18),

          // Daftar Rincian Biaya Tambahan HPP
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Komponen Biaya Tambahan',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.teksUtama,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _daftarBiaya.add(_ItemBiayaInput(nama: '', nominal: ''));
                  });
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Biaya'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_daftarBiaya.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: const Text(
                'Belum ada biaya tambahan. Tekan "Tambah Biaya" untuk memasukkan kemasan, stiker, ongkir, dll.',
                style: TextStyle(fontSize: 13, color: TemaAplikasi.teksRedup),
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < _daftarBiaya.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _daftarBiaya[i].pengontrolNama,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Nama biaya (mis. Kemasan)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _daftarBiaya[i].pengontrolNominal,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              prefixText: 'Rp ',
                              hintText: '0',
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _daftarBiaya[i].buang();
                              _daftarBiaya.removeAt(i);
                            });
                          },
                          icon: const Icon(
                            Icons.close,
                            color: TemaAplikasi.teksRedup,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),

          // Pilihan Mode Simulasi: Target Margin vs Harga Jual Manual
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: true,
                label: Text('Target Margin (%)'),
                icon: Icon(Icons.percent),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text('Harga Jual Manual'),
                icon: Icon(Icons.sell_outlined),
              ),
            ],
            selected: {_modeTargetMargin},
            onSelectionChanged: (pilihan) {
              setState(() => _modeTargetMargin = pilihan.first);
            },
          ),
          const SizedBox(height: 14),

          if (_modeTargetMargin)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Target Margin Keuntungan',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: TemaAplikasi.teksUtama,
                        ),
                      ),
                      Text(
                        FormatRupiah.formatPersen(_targetMarginPersen),
                        style: TemaAplikasi.gayaAngka(
                          ukuran: 16,
                          tebal: FontWeight.w800,
                          warna: TemaAplikasi.navyMerek,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _targetMarginPersen,
                    min: 5,
                    max: 80,
                    divisions: 75,
                    activeColor: TemaAplikasi.navyMerek,
                    onChanged: (nilai) {
                      setState(() => _targetMarginPersen = nilai.roundToDouble());
                    },
                  ),
                ],
              ),
            )
          else
            TextFormField(
              controller: _pengontrolHargaJualManual,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Harga Jual yang Diinginkan',
                prefixText: 'Rp ',
                prefixIcon: Icon(Icons.sell_outlined),
              ),
            ),
          const SizedBox(height: 18),

          // Panel Ringkasan Hasil Perhitungan HPP & Laba
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: TemaAplikasi.navyMerek,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HASIL KALKULASI HPP & LABA',
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: TemaAplikasi.emasVip,
                  ),
                ),
                const SizedBox(height: 14),
                _barisRingkasanGelap(
                  'Modal Awal + Biaya Tambahan',
                  '${FormatRupiah.formatNominal(hasil.hargaBeliAwal)} + ${FormatRupiah.formatNominal(hasil.totalBiayaTambahan)}',
                ),
                const SizedBox(height: 8),
                _barisRingkasanGelap(
                  'Total HPP per Unit',
                  FormatRupiah.formatNominal(hasil.totalHpp),
                  tebal: true,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(color: Colors.white24),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Rekomendasi Harga Jual',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      FormatRupiah.formatNominal(hasil.hargaJual),
                      style: TemaAplikasi.gayaAngka(
                        ukuran: 21,
                        tebal: FontWeight.w800,
                        warna: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Laba Bersih / Unit',
                      style: TextStyle(color: Colors.white70, fontSize: 13.5),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            FormatRupiah.formatNominal(hasil.labaPerUnit),
                            style: TemaAplikasi.gayaAngka(
                              ukuran: 15,
                              tebal: FontWeight.w800,
                              warna: hasil.labaPerUnit >= 0
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFCA5A5),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Margin ${FormatRupiah.formatPersen(hasil.persenMargin)} • Markup ${FormatRupiah.formatPersen(hasil.persenMarkup)}',
                            textAlign: TextAlign.end,
                            style: TemaAplikasi.gayaAngka(
                              ukuran: 12,
                              tebal: FontWeight.w600,
                              warna: hasil.labaPerUnit >= 0
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFCA5A5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (_produkTerpilih != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _sedangMenyimpan
                  ? null
                  : () => _terapkanKeProdukTerpilih(hasil),
              icon: _sedangMenyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                'Simpan HPP & Harga ke "${_produkTerpilih!.namaProduk}"',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisRingkasanGelap(String label, String nilai, {bool tebal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: tebal ? Colors.white : Colors.white70,
              fontSize: 13.5,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          nilai,
          textAlign: TextAlign.end,
          style: TemaAplikasi.gayaAngka(
            ukuran: tebal ? 15.5 : 13.5,
            tebal: tebal ? FontWeight.w800 : FontWeight.w600,
            warna: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _ItemBiayaInput {
  final TextEditingController pengontrolNama;
  final TextEditingController pengontrolNominal;
  final String jenisBiaya;

  _ItemBiayaInput({
    required String nama,
    required String nominal,
    this.jenisBiaya = 'VARIABEL',
  }) : pengontrolNama = TextEditingController(text: nama),
       pengontrolNominal = TextEditingController(text: nominal);

  void buang() {
    pengontrolNama.dispose();
    pengontrolNominal.dispose();
  }
}
