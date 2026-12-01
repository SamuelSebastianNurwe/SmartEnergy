import 'package:supabase_flutter/supabase_flutter.dart';

typedef EnergyRecord = Map<String, dynamic>;

class EnergyRepository {
  final _db = Supabase.instance.client;

  Future<List<EnergyRecord>> fetchAll() async {
    return await _db
        .from('konsumsi_energi')
        .select('id, nama_perangkat, daya_watt, durasi_jam, konsumsi_kwh, kategori, tanggal')
        .order('tanggal', ascending: false)
        .order('id', ascending: false);
  }

  Future<void> addRecord({
    required String namaPerangkat,
    required int dayaWatt,
    required double durasiJam,
    required String kategori,
    required String tanggal,
  }) async {
    final konsumsiKwh = double.parse(((dayaWatt * durasiJam) / 1000).toStringAsFixed(3));
    await _db.from('konsumsi_energi').insert({
      'nama_perangkat': namaPerangkat,
      'daya_watt': dayaWatt,
      'durasi_jam': durasiJam,
      'konsumsi_kwh': konsumsiKwh,
      'kategori': kategori,
      'tanggal': tanggal,
    });
  }

  Future<void> updateRecord({
    required int id,
    required String namaPerangkat,
    required int dayaWatt,
    required double durasiJam,
    required String kategori,
    required String tanggal,
  }) async {
    final konsumsiKwh = double.parse(((dayaWatt * durasiJam) / 1000).toStringAsFixed(3));
    final result = await _db
        .from('konsumsi_energi')
        .update({
          'nama_perangkat': namaPerangkat,
          'daya_watt': dayaWatt,
          'durasi_jam': durasiJam,
          'konsumsi_kwh': konsumsiKwh,
          'kategori': kategori,
          'tanggal': tanggal,
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Data energi tidak ditemukan atau tidak dapat diubah.');
    }
  }

  Future<void> deleteRecord(int id) async {
    final result = await _db
        .from('konsumsi_energi')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Data energi tidak dapat dihapus.');
    }
  }
}
