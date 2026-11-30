import 'package:flutter/material.dart';

/// Pembungkus animasi skala lembut saat kartu ditekan tanpa menghalangi gestur klik di dalamnya.
class EfekTekanHalus extends StatefulWidget {
  final Widget child;
  final double skalaTekan;

  const EfekTekanHalus({
    super.key,
    required this.child,
    this.skalaTekan = 0.97,
  });

  @override
  State<EfekTekanHalus> createState() => _EfekTekanHalusState();
}

class _EfekTekanHalusState extends State<EfekTekanHalus> {
  bool _sedangDitekan = false;

  void _aturStatusTekan(bool ditekan) {
    if (_sedangDitekan == ditekan) {
      return;
    }
    setState(() {
      _sedangDitekan = ditekan;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _aturStatusTekan(true),
      onPointerUp: (_) => _aturStatusTekan(false),
      onPointerCancel: (_) => _aturStatusTekan(false),
      child: AnimatedScale(
        scale: _sedangDitekan ? widget.skalaTekan : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
