import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `sesi_kelas`.
class SesiKelas {
  const SesiKelas({
    this.id,
    required this.jadwalId,
    required this.tanggal,
    this.statusKehadiranUstadz = StatusKehadiranUstadz.hadir,
    this.ustadzPenggantiId,
    this.catatan,
  });

  final int? id;
  final int jadwalId;
  final String tanggal;
  final StatusKehadiranUstadz statusKehadiranUstadz;
  final int? ustadzPenggantiId;
  final String? catatan;

  factory SesiKelas.fromMap(Map<String, Object?> map) => SesiKelas(
    id: map['id'] as int?,
    jadwalId: map['jadwal_id'] as int,
    tanggal: map['tanggal'] as String,
    statusKehadiranUstadz: StatusKehadiranUstadz.fromDb(
      map['status_kehadiran_ustadz'] as String?,
    ),
    ustadzPenggantiId: map['ustadz_pengganti_id'] as int?,
    catatan: map['catatan'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'jadwal_id': jadwalId,
    'tanggal': tanggal,
    'status_kehadiran_ustadz': statusKehadiranUstadz.toDb,
    'ustadz_pengganti_id': ustadzPenggantiId,
    'catatan': catatan,
  };

  SesiKelas copyWith({
    Object? id = _unset,
    int? jadwalId,
    String? tanggal,
    StatusKehadiranUstadz? statusKehadiranUstadz,
    Object? ustadzPenggantiId = _unset,
    Object? catatan = _unset,
  }) => SesiKelas(
    id: identical(id, _unset) ? this.id : id as int?,
    jadwalId: jadwalId ?? this.jadwalId,
    tanggal: tanggal ?? this.tanggal,
    statusKehadiranUstadz:
        statusKehadiranUstadz ?? this.statusKehadiranUstadz,
    ustadzPenggantiId: identical(ustadzPenggantiId, _unset)
        ? this.ustadzPenggantiId
        : ustadzPenggantiId as int?,
    catatan: identical(catatan, _unset) ? this.catatan : catatan as String?,
  );
}
