import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../konfigurasi/tema_aplikasi.dart';

/// Halaman pemindai kamera offline untuk membaca barcode atau QR Code SKU barang.
class HalamanScanBarcode extends StatefulWidget {
  final String judulHalaman;

  const HalamanScanBarcode({
    super.key,
    this.judulHalaman = 'Pindai Barcode / QR SKU',
  });

  @override
  State<HalamanScanBarcode> createState() => _HalamanScanBarcodeState();
}

class _HalamanScanBarcodeState extends State<HalamanScanBarcode> {
  final MobileScannerController _pengontrolKamera = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _sudahTerdeteksi = false;

  @override
  void dispose() {
    _pengontrolKamera.dispose();
    super.dispose();
  }

  void _tanganiHasilPindai(BarcodeCapture tangkapan) {
    if (_sudahTerdeteksi) {
      return;
    }

    for (final kode in tangkapan.barcodes) {
      final nilaiMentah = kode.rawValue?.trim();
      if (nilaiMentah != null && nilaiMentah.isNotEmpty) {
        _sudahTerdeteksi = true;
        Navigator.of(context).pop(nilaiMentah);
        return;
      }
    }
  }

  Future<void> _bukaDialogInputManual() async {
    final pengontrolSku = TextEditingController();
    final kodeManual = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input Kode SKU Manual'),
        content: TextField(
          controller: pengontrolSku,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Kode SKU / Barcode',
            hintText: 'Contoh: VIP-KOP-001',
          ),
          onSubmitted: (nilai) {
            final bersih = nilai.trim();
            if (bersih.isNotEmpty) {
              Navigator.of(ctx).pop(bersih);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final bersih = pengontrolSku.text.trim();
              if (bersih.isNotEmpty) {
                Navigator.of(ctx).pop(bersih);
              }
            },
            child: const Text('Gunakan Kode'),
          ),
        ],
      ),
    );
    pengontrolSku.dispose();

    if (kodeManual != null && kodeManual.isNotEmpty && mounted) {
      _sudahTerdeteksi = true;
      Navigator.of(context).pop(kodeManual);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.judulHalaman,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _pengontrolKamera,
            builder: (context, status, _) {
              final lampuNyala = status.torchState == TorchState.on;
              return IconButton(
                onPressed: () => _pengontrolKamera.toggleTorch(),
                tooltip: 'Lampu Senter',
                icon: Icon(
                  lampuNyala ? Icons.flash_on : Icons.flash_off,
                  color: lampuNyala ? TemaAplikasi.peringatanAmber : Colors.white,
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _pengontrolKamera,
            onDetect: _tanganiHasilPindai,
            errorBuilder: (context, kesalahan, _) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.no_photography_outlined,
                        color: Colors.white70,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Kamera tidak dapat diakses (${kesalahan.errorCode.name}). '
                        'Pastikan izin kamera sudah diaktifkan.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Bingkai bidik di tengah layar agar pengguna mudah mengarahkan barcode
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: TemaAplikasi.hijauLembut,
                  width: 2.5,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Arahkan kamera ke barcode kemasan atau stiker QR produk. '
                    'Pemindaian berjalan 100% offline di perangkat ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _bukaDialogInputManual,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                    label: const Text('Ketik Kode SKU Manual'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
