import 'package:supabase_flutter/supabase_flutter.dart';
import '../log_belajar.dart';

class LogBelajarRepository {
  final SupabaseClient _client;

  LogBelajarRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  static const String _tableName = 'log_belajar';

  Future<List<LogBelajar>> getAllLogs() async {
    final response = await _client
        .from(_tableName)
        .select('id, user_id, materi, sumber_belajar, durasi_menit, tanggal, created_at')
        .order('tanggal', ascending: false)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => LogBelajar.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> createLog({
    required String materi,
    required String sumberBelajar,
    required int durasiMenit,
    required DateTime tanggal,
  }) async {
    final payload = LogBelajar.toPayload(
      materi: materi,
      sumberBelajar: sumberBelajar,
      durasiMenit: durasiMenit,
      tanggal: tanggal,
    );

    await _client.from(_tableName).insert(payload);
  }

  Future<void> updateLog({
    required String id,
    required String materi,
    required String sumberBelajar,
    required int durasiMenit,
    required DateTime tanggal,
  }) async {
    final payload = LogBelajar.toPayload(
      materi: materi,
      sumberBelajar: sumberBelajar,
      durasiMenit: durasiMenit,
      tanggal: tanggal,
    );

    await _client.from(_tableName).update(payload).eq('id', id);
  }

  Future<void> deleteLog(String id) async {
    await _client.from(_tableName).delete().eq('id', id);
  }
}