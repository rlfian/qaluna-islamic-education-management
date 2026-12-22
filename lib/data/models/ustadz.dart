const Object _unset = Object();

/// Model untuk tabel `ustadz`.
class Ustadz {
  const Ustadz({
    this.id,
    required this.uuid,
    required this.nama,
    this.noWa,
    this.spesialisasi,
    this.isActive = 1,
  });

  final int? id;
  final String uuid;
  final String nama;
  final String? noWa;
  final String? spesialisasi;
  final int isActive;

  factory Ustadz.fromMap(Map<String, Object?> map) => Ustadz(
    id: map['id'] as int?,
    uuid: map['uuid'] as String,
    nama: map['nama'] as String,
    noWa: map['no_wa'] as String?,
    spesialisasi: map['spesialisasi'] as String?,
    isActive: map['is_active'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'uuid': uuid,
    'nama': nama,
    'no_wa': noWa,
    'spesialisasi': spesialisasi,
    'is_active': isActive,
  };

  Ustadz copyWith({
    Object? id = _unset,
    String? uuid,
    String? nama,
    Object? noWa = _unset,
    Object? spesialisasi = _unset,
    int? isActive,
  }) => Ustadz(
    id: identical(id, _unset) ? this.id : id as int?,
    uuid: uuid ?? this.uuid,
    nama: nama ?? this.nama,
    noWa: identical(noWa, _unset) ? this.noWa : noWa as String?,
    spesialisasi: identical(spesialisasi, _unset)
        ? this.spesialisasi
        : spesialisasi as String?,
    isActive: isActive ?? this.isActive,
  );
}
