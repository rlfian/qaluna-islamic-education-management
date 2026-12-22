const Object _unset = Object();

/// Model untuk tabel `jadwal_kelas`.
class JadwalKelas {
  const JadwalKelas({
    this.id,
    required this.hariKe,
    required this.jamMulai,
    required this.jamSelesai,
    required this.namaKelas,
    required this.ruangan,
    required this.ustadzUtamaId,
    this.isActive = 1,
  });

  final int? id;
  final int hariKe;
  final String jamMulai;
  final String jamSelesai;
  final String namaKelas;
  final String ruangan;
  final int ustadzUtamaId;
  final int isActive;

  factory JadwalKelas.fromMap(Map<String, Object?> map) => JadwalKelas(
    id: map['id'] as int?,
    hariKe: map['hari_ke'] as int,
    jamMulai: map['jam_mulai'] as String,
    jamSelesai: map['jam_selesai'] as String,
    namaKelas: map['nama_kelas'] as String,
    ruangan: map['ruangan'] as String,
    ustadzUtamaId: map['ustadz_utama_id'] as int,
    isActive: map['is_active'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'hari_ke': hariKe,
    'jam_mulai': jamMulai,
    'jam_selesai': jamSelesai,
    'nama_kelas': namaKelas,
    'ruangan': ruangan,
    'ustadz_utama_id': ustadzUtamaId,
    'is_active': isActive,
  };

  JadwalKelas copyWith({
    Object? id = _unset,
    int? hariKe,
    String? jamMulai,
    String? jamSelesai,
    String? namaKelas,
    String? ruangan,
    int? ustadzUtamaId,
    int? isActive,
  }) => JadwalKelas(
    id: identical(id, _unset) ? this.id : id as int?,
    hariKe: hariKe ?? this.hariKe,
    jamMulai: jamMulai ?? this.jamMulai,
    jamSelesai: jamSelesai ?? this.jamSelesai,
    namaKelas: namaKelas ?? this.namaKelas,
    ruangan: ruangan ?? this.ruangan,
    ustadzUtamaId: ustadzUtamaId ?? this.ustadzUtamaId,
    isActive: isActive ?? this.isActive,
  );
}
