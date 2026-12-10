import 'dart:typed_data';

/// Printer thermal Bluetooth untuk nota. Implementasi menyusul setelah printer dipilih.
abstract class NotaPrinter {
  bool get tersedia;
  Future<void> cetak(Uint8List pdf);
}

class PrinterBelumDiatur implements NotaPrinter {
  @override
  bool get tersedia => false;

  @override
  Future<void> cetak(Uint8List pdf) async =>
      throw UnsupportedError('Printer Bluetooth belum diatur.');
}
