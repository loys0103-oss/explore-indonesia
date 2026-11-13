import 'package:flutter/widgets.dart';

/// Tandai SEMUA widget di bawah [akar] supaya digambar ulang.
///
/// Dipakai saat bahasa atau mata uang diganti. Bedanya dengan membuat ulang
/// halaman (misal memberi Key baru): di sini halaman TIDAK dibuat dari nol,
/// jadi posisi gulir, isian, dan tab yang terbuka tetap seperti semula.
/// Widget `const` juga ikut digambar ulang (biasanya dilewati Flutter).
///
/// Perumpamaan: bukan membongkar rumah lalu membangun lagi, tetapi hanya
/// mengecat ulang semua dinding dengan warna (bahasa) yang baru.
void gambarUlangSemua(Element akar) {
  void tandai(Element e) {
    e.markNeedsBuild();
    e.visitChildren(tandai);
  }

  akar.visitChildren(tandai);
}
