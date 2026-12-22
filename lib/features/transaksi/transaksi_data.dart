import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../barang/barang_data.dart';
import '../dashboard/dashboard_data.dart';
import '../denda/denda_data.dart';
import '../kasir/kasir_data.dart';

/// Jumlah per status + 'aktif' (berjalan dan terlambat) untuk badge navigasi.
final jumlahTransaksiProvider = FutureProvider<Map<String, int>>((ref) async {
  final r = await ref.watch(apiProvider).get('/transaksi/jumlah');
  final d = (r['data'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
  return {...d, 'aktif': (d['berjalan'] ?? 0) + (d['terlambat'] ?? 0)};
});

typedef FilterTransaksi = ({String? status, String q});

final transaksiListProvider =
    FutureProvider.autoDispose.family<Halaman<Transaksi>, FilterTransaksi>((ref, f) async {
  final r = await ref.watch(apiProvider).get('/transaksi', {'status': f.status, 'q': f.q, 'per_page': 100});
  return Halaman.parse(r, Transaksi.fromJson);
});

final transaksiDetailProvider = FutureProvider.autoDispose.family<Transaksi, int>((ref, id) async {
  final r = await ref.watch(apiProvider).get('/transaksi/$id');
  return Transaksi.fromJson((r['data'] as Map).cast());
});

class Nota {
  Nota(this.transaksi, this.judul, this.tanggal, this.pesan, this.waUrl);
  final Transaksi transaksi;
  final String judul, tanggal, pesan;
  final String? waUrl;
}

final notaProvider = FutureProvider.autoDispose.family<Nota, int>((ref, id) async {
  final r = await ref.watch(apiProvider).get('/transaksi/$id/nota');
  final n = (r['nota'] as Map).cast<String, dynamic>();
  return Nota(Transaksi.fromJson((r['data'] as Map).cast()), n['judul'] as String, '${n['tanggal_nota']}',
      n['pesan_whatsapp'] as String, n['whatsapp_url'] as String?);
});

/// Aksi transaksi. Setiap aksi menyegarkan daftar, jumlah, dan dashboard.
class TransaksiRepo {
  TransaksiRepo(this.ref);
  final Ref ref;
  Api get _api => ref.read(apiProvider);

  void _segarkan([int? id]) {
    ref.invalidate(jumlahTransaksiProvider);
    ref.invalidate(transaksiListProvider);
    if (id != null) ref.invalidate(transaksiDetailProvider(id));
    ref.invalidate(katalogProvider);
    ref.invalidate(ringkasanProvider);
    ref.invalidate(pendapatanProvider);
    ref.invalidate(barangListProvider);
    ref.invalidate(dendaListProvider);
  }

  Future<(Transaksi, String)> buat(Map<String, dynamic> data) async {
    final r = await _api.post('/transaksi', data);
    _segarkan();
    return (Transaksi.fromJson((r['data'] as Map).cast()), r['message'] as String);
  }

  Future<(Transaksi, String)> ubah(int id, Map<String, dynamic> data) async {
    final r = await _api.put('/transaksi/$id', data);
    _segarkan(id);
    return (Transaksi.fromJson((r['data'] as Map).cast()), r['message'] as String);
  }

  Future<String> ambil(int id, {bool lunasiSisa = false, String? metode}) async {
    final r = await _api.post('/transaksi/$id/ambil', {'lunasi_sisa': lunasiSisa, 'metode_bayar': metode});
    _segarkan(id);
    return r['message'] as String;
  }

  Future<String> kembalikan(int id, {int? dendaJumlah, String? dendaAlasan, String? metode}) async {
    final r = await _api.post('/transaksi/$id/kembalikan',
        {'denda_jumlah': dendaJumlah, 'denda_alasan': dendaAlasan, 'metode_bayar': metode});
    _segarkan(id);
    return r['message'] as String;
  }

  /// Membatalkan "Terima barang kembali": status kembali Berjalan.
  Future<String> batalKembali(int id, {bool batalkanPelunasan = false, bool hapusDenda = false}) async {
    final r = await _api.post('/transaksi/$id/batal-kembali', {'batalkan_pelunasan': batalkanPelunasan, 'hapus_denda': hapusDenda});
    _segarkan(id);
    return r['message'] as String;
  }

  Future<String> hapus(int id) async {
    final r = await _api.delete('/transaksi/$id');
    _segarkan();
    return r['message'] as String;
  }
}

final transaksiRepoProvider = Provider((ref) => TransaksiRepo(ref));
