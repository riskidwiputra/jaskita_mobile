import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../dashboard/dashboard_data.dart';
import '../kasir/kasir_data.dart';

typedef FilterBarang = ({String? type, String? status, String q, String sort});

final barangListProvider = FutureProvider.autoDispose.family<Halaman<Barang>, FilterBarang>((ref, f) async {
  final r = await ref.watch(apiProvider).get('/barang', {
    'type': f.type,
    'status': f.status,
    'q': f.q,
    'sort': f.sort,
    'per_page': 100,
  });
  return Halaman.parse(r, Barang.fromJson);
});

class BarangRepo {
  BarangRepo(this.ref);
  final Ref ref;

  void _segarkan() {
    ref.invalidate(barangListProvider);
    ref.invalidate(katalogProvider);
    ref.invalidate(ringkasanProvider);
  }

  Future<String> simpan({int? id, required Map<String, dynamic> data, XFile? foto, XFile? video}) async {
    final form = FormData.fromMap({
      ...data..removeWhere((k, v) => v == null),
      if (foto != null) 'foto': await MultipartFile.fromFile(foto.path, filename: foto.name),
      if (video != null) 'video': await MultipartFile.fromFile(video.path, filename: video.name),
    });
    final api = ref.read(apiProvider);
    final r = await (id == null ? api.post('/barang', form) : api.post('/barang/$id', form));
    _segarkan();
    return r['message'] as String;
  }

  Future<String> hapus(int id) async {
    final r = await ref.read(apiProvider).delete('/barang/$id');
    _segarkan();
    return r['message'] as String;
  }
}

final barangRepoProvider = Provider((ref) => BarangRepo(ref));
