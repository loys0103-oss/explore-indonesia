import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../widgets/pesan_singkat.dart';

/// Menyalin teks ke clipboard (papan klip), lalu menampilkan pesan.
/// Berfungsi di Chrome dan HP tanpa paket tambahan.
Future<void> salinTeks(
  BuildContext context,
  String teks, {
  String pesan = 'Disalin ke clipboard',
}) async {
  await Clipboard.setData(ClipboardData(text: teks));
  if (context.mounted) tampilkanPesan(context, pesan);
}
