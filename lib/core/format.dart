import 'package:intl/intl.dart';

final _rp = NumberFormat.decimalPattern('id_ID');

/// Rp150.000 (tanpa spasi, sesuai web).
String rupiah(num? n) => 'Rp${_rp.format(n ?? 0)}';

DateTime? parseTanggal(String? s) => s == null || s.isEmpty ? null : DateTime.tryParse(s);

String isoTanggal(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// 12 Des
String tglPendek(DateTime? d) => d == null ? '-' : DateFormat('d MMM', 'id_ID').format(d);

/// 12 Des 2026
String tglSedang(DateTime? d) => d == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(d);

/// Kamis, 10 Desember 2026
String tglPanjang(DateTime d) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);

DateTime hariIni() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

int lamaHari(DateTime a, DateTime b) => b.difference(a).inDays + 1;

/// Mengambil angka saja dari isian rupiah ("150.000" -> 150000).
int angka(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
