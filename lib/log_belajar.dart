class LogBelajar {
  final String id;
  final String userId;
  final String materi;
  final String sumberBelajar;
  final int durasiMenit;
  final DateTime tanggal;
  final DateTime createdAt;

  LogBelajar({
    required this.id,
    required this.userId,
    required this.materi,
    required this.sumberBelajar,
    required this.durasiMenit,
    required this.tanggal,
    required this.createdAt,
  });

  factory LogBelajar.fromMap(Map<String, dynamic> map) {
    return LogBelajar(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      materi: map['materi'] as String,
      sumberBelajar: map['sumber_belajar'] as String,
      durasiMenit: (map['durasi_menit'] as num).toInt(),
      tanggal: DateTime.parse(map['tanggal'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  static Map<String, dynamic> toPayload({
    required String materi,
    required String sumberBelajar,
    required int durasiMenit,
    required DateTime tanggal,
  }) {
    final formattedDate =
        '${tanggal.year.toString().padLeft(4, '0')}-'
        '${tanggal.month.toString().padLeft(2, '0')}-'
        '${tanggal.day.toString().padLeft(2, '0')}';

    return {
      'materi': materi,
      'sumber_belajar': sumberBelajar,
      'durasi_menit': durasiMenit,
      'tanggal': formattedDate,
    };
  }
}