import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';

typedef FilterKatalog = ({DateTime mulai, DateTime kembali, bool booking, String? type, String q});

class Katalog {
  Katalog(this.items, this.bisaDipilih, this.tanggalKunci);
  final List<KatalogItem> items;
  final int bisaDipilih;
  final DateTime? tanggalKunci;
}

final katalogProvider = FutureProvider.autoDispose.family<Katalog, FilterKatalog>((ref, f) async {
  final r = await ref.watch(apiProvider).get('/kasir/katalog', {
    'mulai': isoTanggal(f.mulai),
    'kembali': isoTanggal(f.kembali),
    'jenis': f.booking ? 'booking' : 'sewa',
    'type': f.type,
    'q': f.q,
  });
  final meta = (r['meta'] as Map).cast<String, dynamic>();
  return Katalog(
    [for (final x in r['data'] as List) KatalogItem.fromJson((x as Map).cast())],
    (meta['bisa_dipilih'] as num).toInt(),
    parseTanggal(meta['tanggal_kunci'] as String?),
  );
});

const tipeBarang = ['Jas Pria', 'Celana Pria', 'Jas Wanita', 'Celana Wanita', 'Rok Wanita', 'Dasi'];
const pilihanJaminan = ['KTP', 'SIM', 'KTM', 'Lainnya'];

/// Isi kasir (pesanan yang sedang dicatat). Bertahan saat pindah menu atau membuka sheet di HP.
class KasirState {
  KasirState({
    required this.booking,
    required this.mulai,
    required this.kembali,
    this.type,
    this.q = '',
    this.keranjang = const [],
    this.nama = '',
    this.noHp = '',
    this.jaminan = 'KTP',
    this.jaminanLain = '',
    this.dp = false,
    this.metode = 'tunai',
    this.harga = 0,
    this.jumlahDp = 0,
    this.keterangan = '',
    this.versi = 0,
  });

  final bool booking, dp;
  final DateTime mulai, kembali;
  final String? type;
  final String q, nama, noHp, jaminan, jaminanLain, metode, keterangan;
  final List<KatalogItem> keranjang;
  final int harga, jumlahDp;

  /// Naik setiap form dikosongkan, supaya isian teks dibuat ulang.
  final int versi;

  bool get skemaDp => booking || dp;
  int get dibayar => skemaDp ? jumlahDp : harga;
  int get sisa => (harga - dibayar).clamp(0, 1 << 31);
  int get lama => lamaHari(mulai, kembali);
  bool dipilih(int id) => keranjang.any((k) => k.id == id);

  KasirState copyWith({
    bool? booking,
    DateTime? mulai,
    DateTime? kembali,
    Object? type = _x,
    String? q,
    List<KatalogItem>? keranjang,
    String? nama,
    String? noHp,
    String? jaminan,
    String? jaminanLain,
    bool? dp,
    String? metode,
    int? harga,
    int? jumlahDp,
    String? keterangan,
    int? versi,
  }) =>
      KasirState(
        booking: booking ?? this.booking,
        mulai: mulai ?? this.mulai,
        kembali: kembali ?? this.kembali,
        type: type == _x ? this.type : type as String?,
        q: q ?? this.q,
        keranjang: keranjang ?? this.keranjang,
        nama: nama ?? this.nama,
        noHp: noHp ?? this.noHp,
        jaminan: jaminan ?? this.jaminan,
        jaminanLain: jaminanLain ?? this.jaminanLain,
        dp: dp ?? this.dp,
        metode: metode ?? this.metode,
        harga: harga ?? this.harga,
        jumlahDp: jumlahDp ?? this.jumlahDp,
        keterangan: keterangan ?? this.keterangan,
        versi: versi ?? this.versi,
      );

  static const _x = Object();
}

class Kasir extends Notifier<KasirState> {
  @override
  KasirState build() {
    final t = hariIni();
    return KasirState(booking: false, mulai: t, kembali: t.add(const Duration(days: 2)));
  }

  void set(KasirState Function(KasirState s) f) => state = f(state);

  /// Pindah Sewa sekarang / Booking. Booking mulai paling cepat besok; keranjang dikosongkan
  /// karena ketersediaan barang berubah menurut tanggal.
  void setBooking(bool b) {
    if (b == state.booking) return;
    final t = hariIni();
    final mulai = b ? t.add(const Duration(days: 3)) : t;
    state = state.copyWith(booking: b, mulai: mulai, kembali: mulai.add(const Duration(days: 2)), keranjang: []);
  }

  void setTanggal(DateTime mulai, DateTime kembali) =>
      state = state.copyWith(mulai: mulai, kembali: kembali, keranjang: []);

  void toggle(KatalogItem item) {
    final k = [...state.keranjang];
    final i = k.indexWhere((x) => x.id == item.id);
    i >= 0 ? k.removeAt(i) : k.add(item);
    state = state.copyWith(keranjang: k);
  }

  void kosongkanKeranjang() => state = state.copyWith(keranjang: []);

  void reset() {
    final b = build();
    state = KasirState(
        booking: state.booking,
        mulai: state.booking ? state.mulai : b.mulai,
        kembali: state.booking ? state.kembali : b.kembali,
        versi: state.versi + 1);
  }

  Map<String, dynamic> payload() {
    final s = state;
    return {
      'jenis': s.booking ? 'booking' : 'sewa',
      'nama_penyewa_manual': s.nama.trim(),
      'no_hp_manual': s.noHp.trim().isEmpty ? null : s.noHp.trim(),
      'jenis_jaminan': s.jaminan == 'Lainnya' ? s.jaminanLain.trim() : s.jaminan,
      'tanggal_sewa': isoTanggal(s.mulai),
      'tanggal_kembali_rencana': isoTanggal(s.kembali),
      'harga_sewa': s.harga,
      'skema_bayar': s.booking ? null : (s.dp ? 'dp' : 'lunas'),
      'jumlah_dibayar': s.skemaDp ? s.jumlahDp : null,
      'metode_bayar': s.metode,
      'keterangan': s.keterangan.trim().isEmpty ? null : s.keterangan.trim(),
      'barang_ids': [for (final k in s.keranjang) k.id],
    };
  }

  /// Pesan untuk isian yang belum lengkap, sebelum dikirim ke server.
  Map<String, String> periksa() {
    final s = state;
    return {
      if (s.keranjang.isEmpty) 'barang_ids': 'Pilih minimal satu barang dari katalog.',
      if (s.nama.trim().isEmpty) 'nama_penyewa_manual': 'Nama penyewa belum diisi.',
      if (s.jaminan == 'Lainnya' && s.jaminanLain.trim().isEmpty) 'jenis_jaminan': 'Tulis jenis jaminan lainnya.',
      if (s.harga <= 0) 'harga_sewa': 'Harga sewa belum diisi.',
      if (s.skemaDp && s.jumlahDp <= 0) 'jumlah_dibayar': s.booking ? 'Booking wajib DP. Isi jumlah DP.' : 'Jumlah DP belum diisi.',
      if (s.skemaDp && s.jumlahDp > s.harga && s.harga > 0) 'jumlah_dibayar': 'DP tidak boleh melebihi harga sewa.',
    };
  }
}

final kasirProvider = NotifierProvider<Kasir, KasirState>(Kasir.new);
