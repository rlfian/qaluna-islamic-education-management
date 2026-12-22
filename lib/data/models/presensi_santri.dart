import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `presensi_santri`.
class PresensiSantri {
  const PresensiSantri({
    this.id,
    required this.santriId,
    required this.tanggal,
    required this.status,
    this.keterangan,
  });

  final int? id;
  final int santriId;
  final String tanggal;
  final StatusPresensi status;
  final String? keterangan;

  factory PresensiSantri.fromMap(Map<String, Object?> map) => PresensiSantri(
    id: map['id'] as int?,
    santriId: map['santri_id'] as int,
    tanggal: map['tanggal'] as String,
    status: StatusPresensi.fromDb(map['status'] as String?),
    keterangan: map['keterangan'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'santri_id': santriId,
    'tanggal': tanggal,
    'status': status.toDb,
    'keterangan': keterangan,
  };

  PresensiSantri copyWith({
    Object? id = _unset,
    int? santriId,
    String? tanggal,
    StatusPresensi? status,
    Object? keterangan = _unset,
  }) => PresensiSantri(
    id: identical(id, _unset) ? this.id : id as int?,
    santriId: santriId ?? this.santriId,
    tanggal: tanggal ?? this.tanggal,
    status: status ?? this.status,
    keterangan: identical(keterangan, _unset)
        ? this.keterangan
        : keterangan as String?,
  );
}
