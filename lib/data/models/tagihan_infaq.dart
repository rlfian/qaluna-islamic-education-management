import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `tagihan_infaq`.
class TagihanInfaq {
  const TagihanInfaq({
    this.id,
    required this.santriId,
    required this.periodeBulan,
    required this.nominalPokok,
    required this.nominalQrisUnik,
    this.grupBayarKode,
    this.statusPembayaran = StatusPembayaran.belumDikirim,
    this.metodeBayar,
    this.tanggalLunas,
    this.catatanPembayaran,
  });

  final int? id;
  final int santriId;
  final String periodeBulan;
  final int nominalPokok;
  final int nominalQrisUnik;
  final int? grupBayarKode;
  final StatusPembayaran statusPembayaran;
  final String? metodeBayar;
  final String? tanggalLunas;
  final String? catatanPembayaran;

  factory TagihanInfaq.fromMap(Map<String, Object?> map) => TagihanInfaq(
    id: map['id'] as int?,
    santriId: map['santri_id'] as int,
    periodeBulan: map['periode_bulan'] as String,
    nominalPokok: map['nominal_pokok'] as int,
    nominalQrisUnik: map['nominal_qris_unik'] as int,
    grupBayarKode: map['grup_bayar_kode'] as int?,
    statusPembayaran: StatusPembayaran.fromDb(
      map['status_pembayaran'] as String?,
    ),
    metodeBayar: map['metode_bayar'] as String?,
    tanggalLunas: map['tanggal_lunas'] as String?,
    catatanPembayaran: map['catatan_pembayaran'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'santri_id': santriId,
    'periode_bulan': periodeBulan,
    'nominal_pokok': nominalPokok,
    'nominal_qris_unik': nominalQrisUnik,
    'grup_bayar_kode': grupBayarKode,
    'status_pembayaran': statusPembayaran.toDb,
    'metode_bayar': metodeBayar,
    'tanggal_lunas': tanggalLunas,
    'catatan_pembayaran': catatanPembayaran,
  };

  TagihanInfaq copyWith({
    Object? id = _unset,
    int? santriId,
    String? periodeBulan,
    int? nominalPokok,
    int? nominalQrisUnik,
    Object? grupBayarKode = _unset,
    StatusPembayaran? statusPembayaran,
    Object? metodeBayar = _unset,
    Object? tanggalLunas = _unset,
    Object? catatanPembayaran = _unset,
  }) => TagihanInfaq(
    id: identical(id, _unset) ? this.id : id as int?,
    santriId: santriId ?? this.santriId,
    periodeBulan: periodeBulan ?? this.periodeBulan,
    nominalPokok: nominalPokok ?? this.nominalPokok,
    nominalQrisUnik: nominalQrisUnik ?? this.nominalQrisUnik,
    grupBayarKode: identical(grupBayarKode, _unset)
        ? this.grupBayarKode
        : grupBayarKode as int?,
    statusPembayaran: statusPembayaran ?? this.statusPembayaran,
    metodeBayar: identical(metodeBayar, _unset)
        ? this.metodeBayar
        : metodeBayar as String?,
    tanggalLunas: identical(tanggalLunas, _unset)
        ? this.tanggalLunas
        : tanggalLunas as String?,
    catatanPembayaran: identical(catatanPembayaran, _unset)
        ? this.catatanPembayaran
        : catatanPembayaran as String?,
  );
}
