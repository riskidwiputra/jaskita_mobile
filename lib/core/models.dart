import 'format.dart';

int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String? _s(Object? v) => v?.toString();

class Barang {
  Barang.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        kode = _s(j['kode_barang']) ?? '-',
        nama = _s(j['nama_barang']) ?? '',
        type = _s(j['type']) ?? '',
        ukuran = _s(j['ukuran']),
        harga = _i(j['harga_satuan']),
        status = _s(j['status']) ?? 'tersedia',
        dibeliOleh = _s(j['dibeli_oleh']),
        tanggalBeli = _s(j['tanggal_beli']),
        merk = _s(j['merk']),
        toko = _s(j['toko']),
        keterangan = _s(j['keterangan']),
        linkPembelian = _s(j['link_pembelian']),
        lebarDada = j['lebar_dada'] == null ? null : num.tryParse('${j['lebar_dada']}'),
        panjangBadan = j['panjang_badan'] == null ? null : num.tryParse('${j['panjang_badan']}'),
        fotoUrl = _s(j['foto_url']),
        videoUrl = _s(j['video_url']);

  final int id;
  final String kode, nama, type, status;
  final String? ukuran, dibeliOleh, tanggalBeli, merk, toko, keterangan, linkPembelian, fotoUrl, videoUrl;
  final int harga;
  final num? lebarDada, panjangBadan;
  bool get disewa => status == 'disewa';
}

class KatalogItem {
  KatalogItem.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        kode = _s(j['kode_barang']) ?? '-',
        nama = _s(j['nama_barang']) ?? '',
        type = _s(j['type']) ?? '',
        ukuran = _s(j['ukuran']),
        terkunci = j['terkunci'] == true,
        alasan = _s(j['alasan']);
  final int id;
  final String kode, nama, type;
  final String? ukuran, alasan;
  final bool terkunci;
}

class BarangSewa {
  BarangSewa.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        kode = _s(j['kode_barang']),
        nama = _s(j['nama_barang']) ?? 'Barang dihapus',
        ukuran = _s(j['ukuran']),
        type = _s(j['type']);
  final int id;
  final String? kode, ukuran, type;
  final String nama;
}

class Pembayaran {
  Pembayaran.fromJson(Map<String, dynamic> j)
      : jumlah = _i(j['jumlah']),
        jenis = _s(j['jenis']) ?? '',
        metode = _s(j['metode']),
        dibayarPada = DateTime.tryParse('${j['dibayar_pada']}')?.toLocal();
  final int jumlah;
  final String jenis;
  final String? metode;
  final DateTime? dibayarPada;
}

class DendaItem {
  DendaItem.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        transaksiId = _i(j['transaksi_sewa_id']),
        namaPenyewa = _s(j['nama_penyewa']),
        jumlah = _i(j['jumlah']),
        alasan = _s(j['alasan']),
        tanggal = parseTanggal(_s(j['tanggal']));
  final int id, transaksiId, jumlah;
  final String? namaPenyewa, alasan;
  final DateTime? tanggal;
}

class Transaksi {
  Transaksi.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        status = _s(j['status']) ?? 'berjalan',
        statusTampilan = _s(j['status_tampilan']) ?? 'berjalan',
        terlambatHari = _i(j['terlambat_hari']),
        namaPenyewa = _s(j['nama_penyewa']) ?? '-',
        noHp = _s(j['no_hp']),
        jaminan = _s(j['jenis_jaminan']) ?? '-',
        keterangan = _s(j['keterangan']),
        tanggalSewa = parseTanggal(_s(j['tanggal_sewa'])),
        tanggalKembali = parseTanggal(_s(j['tanggal_kembali_rencana'])),
        tanggalKembaliAktual = parseTanggal(_s(j['tanggal_kembali_aktual'])),
        tanggalKunci = parseTanggal(_s(j['tanggal_kunci'])),
        harga = _i(j['harga_sewa']),
        skema = _s(j['skema_bayar']) ?? 'lunas',
        dibayar = _i(j['dibayar']),
        sisa = _i(j['sisa']),
        barang = [for (final b in (j['barang'] as List? ?? const [])) BarangSewa.fromJson((b as Map).cast())],
        pembayaran = [for (final b in (j['pembayaran'] as List? ?? const [])) Pembayaran.fromJson((b as Map).cast())],
        denda = [
          for (final b in (j['denda'] as List? ?? const []))
            DendaItem.fromJson({...(b as Map).cast<String, dynamic>(), 'transaksi_sewa_id': j['id']})
        ],
        dibuat = DateTime.tryParse('${j['created_at']}')?.toLocal();

  final int id, terlambatHari, harga, dibayar, sisa;
  final String status, statusTampilan, namaPenyewa, jaminan, skema;
  final String? noHp, keterangan;
  final DateTime? tanggalSewa, tanggalKembali, tanggalKembaliAktual, tanggalKunci, dibuat;
  final List<BarangSewa> barang;
  final List<Pembayaran> pembayaran;
  final List<DendaItem> denda;

  bool get booking => status == 'booking';
  bool get berjalan => status == 'berjalan';
  bool get selesai => status == 'selesai';
  int get totalDenda => denda.fold(0, (a, d) => a + d.jumlah);
  String get kodeBarang => barang.map((b) => b.kode ?? '-').join(', ');
}

class Halaman<T> {
  Halaman(this.items, this.page, this.lastPage, this.total, this.extra);
  final List<T> items;
  final int page, lastPage, total;
  final Map<String, dynamic> extra;
  bool get adaLagi => page < lastPage;

  static Halaman<T> parse<T>(Map<String, dynamic> j, T Function(Map<String, dynamic>) f) {
    final meta = (j['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Halaman(
      [for (final x in j['data'] as List) f((x as Map).cast())],
      _i(meta['current_page'] ?? 1),
      _i(meta['last_page'] ?? 1),
      _i(meta['total'] ?? 0),
      j,
    );
  }
}
