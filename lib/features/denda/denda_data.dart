import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../dashboard/dashboard_data.dart';
import '../transaksi/transaksi_data.dart';

typedef FilterDenda = ({String q, String sort});

final dendaListProvider = FutureProvider.autoDispose.family<Halaman<DendaItem>, FilterDenda>((ref, f) async {
  final r = await ref.watch(apiProvider).get('/denda', {'q': f.q, 'sort': f.sort, 'per_page': 100});
  return Halaman.parse(r, DendaItem.fromJson);
});

class OpsiTransaksi {
  OpsiTransaksi(this.id, this.label, this.status);
  final int id;
  final String label, status;
}

final opsiTransaksiProvider = FutureProvider.autoDispose.family<List<OpsiTransaksi>, String>((ref, q) async {
  final r = await ref.watch(apiProvider).get('/denda/transaksi-options', {'q': q});
  return [
    for (final x in r['data'] as List)
      OpsiTransaksi((x['id'] as num).toInt(), x['label'] as String, x['status_tampilan'] as String),
  ];
});

class DendaRepo {
  DendaRepo(this.ref);
  final Ref ref;

  void _segarkan(int transaksiId) {
    ref.invalidate(dendaListProvider);
    ref.invalidate(ringkasanProvider);
    ref.invalidate(pendapatanProvider);
    ref.invalidate(transaksiDetailProvider(transaksiId));
  }

  Future<String> simpan({int? id, required int transaksiId, required int jumlah, String? alasan}) async {
    final api = ref.read(apiProvider);
    final data = {'transaksi_sewa_id': transaksiId, 'jumlah': jumlah, 'alasan': alasan};
    final r = await (id == null ? api.post('/denda', data) : api.put('/denda/$id', data));
    _segarkan(transaksiId);
    return r['message'] as String;
  }

  Future<String> hapus(DendaItem d) async {
    final r = await ref.read(apiProvider).delete('/denda/${d.id}');
    _segarkan(d.transaksiId);
    return r['message'] as String;
  }
}

final dendaRepoProvider = Provider((ref) => DendaRepo(ref));
