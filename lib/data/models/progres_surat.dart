import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `progres_surat`.
class ProgresSurat {
  const ProgresSurat({
    this.id,
    required this.santriId,
    required this.nomorSurat,
    required this.namaSurat,
    this.statusHafalan = StatusHafalan.belum,
    this.ayatTercapai = 0,
    this.jumlahAyat = 0,
    this.ayatRentang,
    this.tanggalLulus,
    this.terakhirDisetor,
    this.intervalHari = 3,
    this.jumlahLulusMurajaah = 0,
    this.jadwalMurajaahBerikutnya,
  });

  final int? id;
  final int santriId;
  final int nomorSurat;
  final String namaSurat;
  final StatusHafalan statusHafalan;
  final int ayatTercapai;
  final int jumlahAyat;
  final String? ayatRentang;
  final String? tanggalLulus;
  final String? terakhirDisetor;
  final int intervalHari;
  final int jumlahLulusMurajaah;
  final String? jadwalMurajaahBerikutnya;

  factory ProgresSurat.fromMap(Map<String, Object?> map) => ProgresSurat(
    id: map['id'] as int?,
    santriId: map['santri_id'] as int,
    nomorSurat: map['nomor_surat'] as int,
    namaSurat: map['nama_surat'] as String,
    statusHafalan: StatusHafalan.fromDb(map['status_hafalan'] as String?),
    ayatTercapai: map['ayat_tercapai'] as int,
    jumlahAyat: map['jumlah_ayat'] as int,
    ayatRentang: map['ayat_rentang'] as String?,
    tanggalLulus: map['tanggal_lulus'] as String?,
    terakhirDisetor: map['terakhir_disetor'] as String?,
    intervalHari: map['interval_hari'] as int,
    jumlahLulusMurajaah: map['jumlah_lulus_murajaah'] as int,
    jadwalMurajaahBerikutnya:
        map['jadwal_murajaah_berikutnya'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'santri_id': santriId,
    'nomor_surat': nomorSurat,
    'nama_surat': namaSurat,
    'status_hafalan': statusHafalan.toDb,
    'ayat_tercapai': ayatTercapai,
    'jumlah_ayat': jumlahAyat,
    'ayat_rentang': ayatRentang,
    'tanggal_lulus': tanggalLulus,
    'terakhir_disetor': terakhirDisetor,
    'interval_hari': intervalHari,
    'jumlah_lulus_murajaah': jumlahLulusMurajaah,
    'jadwal_murajaah_berikutnya': jadwalMurajaahBerikutnya,
  };

  ProgresSurat copyWith({
    Object? id = _unset,
    int? santriId,
    int? nomorSurat,
    String? namaSurat,
    StatusHafalan? statusHafalan,
    int? ayatTercapai,
    int? jumlahAyat,
    Object? ayatRentang = _unset,
    Object? tanggalLulus = _unset,
    Object? terakhirDisetor = _unset,
    int? intervalHari,
    int? jumlahLulusMurajaah,
    Object? jadwalMurajaahBerikutnya = _unset,
  }) => ProgresSurat(
    id: identical(id, _unset) ? this.id : id as int?,
    santriId: santriId ?? this.santriId,
    nomorSurat: nomorSurat ?? this.nomorSurat,
    namaSurat: namaSurat ?? this.namaSurat,
    statusHafalan: statusHafalan ?? this.statusHafalan,
    ayatTercapai: ayatTercapai ?? this.ayatTercapai,
    jumlahAyat: jumlahAyat ?? this.jumlahAyat,
    ayatRentang: identical(ayatRentang, _unset)
        ? this.ayatRentang
        : ayatRentang as String?,
    tanggalLulus: identical(tanggalLulus, _unset)
        ? this.tanggalLulus
        : tanggalLulus as String?,
    terakhirDisetor: identical(terakhirDisetor, _unset)
        ? this.terakhirDisetor
        : terakhirDisetor as String?,
    intervalHari: intervalHari ?? this.intervalHari,
    jumlahLulusMurajaah: jumlahLulusMurajaah ?? this.jumlahLulusMurajaah,
    jadwalMurajaahBerikutnya: identical(jadwalMurajaahBerikutnya, _unset)
        ? this.jadwalMurajaahBerikutnya
        : jadwalMurajaahBerikutnya as String?,
  );
}
