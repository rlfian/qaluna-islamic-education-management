import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `kas_tpq`.
class KasTpq {
  const KasTpq({
    this.id,
    required this.tanggal,
    required this.jenis,
    required this.kategori,
    required this.nominal,
    this.keterangan,
    this.tagihanInfaqId,
    required this.createdAt,
  });

  final int? id;
  final String tanggal;
  final JenisKas jenis;
  final String kategori;
  final int nominal;
  final String? keterangan;
  final int? tagihanInfaqId;
  final String createdAt;

  factory KasTpq.fromMap(Map<String, Object?> map) => KasTpq(
    id: map['id'] as int?,
    tanggal: map['tanggal'] as String,
    jenis: JenisKas.fromDb(map['jenis'] as String?),
    kategori: map['kategori'] as String,
    nominal: map['nominal'] as int,
    keterangan: map['keterangan'] as String?,
    tagihanInfaqId: map['tagihan_infaq_id'] as int?,
    createdAt: map['created_at'] as String,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'tanggal': tanggal,
    'jenis': jenis.toDb,
    'kategori': kategori,
    'nominal': nominal,
    'keterangan': keterangan,
    'tagihan_infaq_id': tagihanInfaqId,
    'created_at': createdAt,
  };

  KasTpq copyWith({
    Object? id = _unset,
    String? tanggal,
    JenisKas? jenis,
    String? kategori,
    int? nominal,
    Object? keterangan = _unset,
    Object? tagihanInfaqId = _unset,
    String? createdAt,
  }) => KasTpq(
    id: identical(id, _unset) ? this.id : id as int?,
    tanggal: tanggal ?? this.tanggal,
    jenis: jenis ?? this.jenis,
    kategori: kategori ?? this.kategori,
    nominal: nominal ?? this.nominal,
    keterangan: identical(keterangan, _unset)
        ? this.keterangan
        : keterangan as String?,
    tagihanInfaqId: identical(tagihanInfaqId, _unset)
        ? this.tagihanInfaqId
        : tagihanInfaqId as int?,
    createdAt: createdAt ?? this.createdAt,
  );
}
