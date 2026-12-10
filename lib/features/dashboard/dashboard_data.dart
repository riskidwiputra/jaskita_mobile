import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/models.dart';

class Ringkasan {
  Ringkasan(this.d, this.harusKembali);
  final Map<String, dynamic> d;
  final List<Transaksi> harusKembali;
  int n(String k) => (d[k] as num?)?.toInt() ?? 0;
}

final ringkasanProvider = FutureProvider<Ringkasan>((ref) async {
  final r = await ref.watch(apiProvider).get('/dashboard/ringkasan');
  return Ringkasan((r['data'] as Map).cast(),
      [for (final x in r['harus_kembali'] as List) Transaksi.fromJson((x as Map).cast())]);
});

class TitikGrafik {
  TitikGrafik(Map<String, dynamic> j)
      : label = '${j['label']}',
        total = (j['total'] as num?)?.toInt(),
        disorot = j['disorot'] == true;
  final String label;
  final int? total;
  final bool disorot;
}

class Pendapatan {
  Pendapatan(Map<String, dynamic> j)
      : kotor = (j['pendapatan_kotor'] as num).toInt(),
        pengeluaran = (j['pengeluaran_operasional'] as num).toInt(),
        bersih = (j['pendapatan_bersih'] as num).toInt(),
        tren = (j['tren_persen'] as num?)?.toInt(),
        trenTeks = j['tren_teks'] as String?,
        grafik = [for (final x in j['grafik'] as List) TitikGrafik((x as Map).cast())];
  final int kotor, pengeluaran, bersih;
  final int? tren;
  final String? trenTeks;
  final List<TitikGrafik> grafik;
}

const periodeDashboard = [
  ('hari_ini', 'Hari ini'),
  ('minggu_ini', 'Minggu ini'),
  ('bulan_ini', 'Bulan ini'),
  ('tahun_ini', 'Tahun ini'),
  ('keseluruhan', 'Keseluruhan'),
];

final pendapatanProvider = FutureProvider.family<Pendapatan, String>((ref, periode) async {
  final r = await ref.watch(apiProvider).get('/dashboard/pendapatan', {'periode': periode});
  return Pendapatan((r['data'] as Map).cast());
});
