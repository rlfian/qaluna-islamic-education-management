import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `santri`.
class Santri {
  const Santri({
    this.id,
    required this.uuid,
    required this.nama,
    required this.namaWali,
    this.noWaWali,
    required this.levelBacaan,
    this.nilaiTajwidTerakhir = 'B+',
    this.catatanRapor,
    required this.kodeAksesRapor,
    this.pinRapor,
    this.statusInfaq = StatusInfaq.reguler,
    this.nominalInfaqKhusus,
    this.kodeUnikInfaq,
    this.isActive = 1,
  });

  final int? id;
  final String uuid;
  final String nama;
  final String namaWali;
  final String? noWaWali;
  final String levelBacaan;
  final String nilaiTajwidTerakhir;
  final String? catatanRapor;
  final String kodeAksesRapor;
  final String? pinRapor;
  final StatusInfaq statusInfaq;
  final int? nominalInfaqKhusus;
  final int? kodeUnikInfaq;
  final int isActive;

  factory Santri.fromMap(Map<String, Object?> map) => Santri(
    id: map['id'] as int?,
    uuid: map['uuid'] as String,
    nama: map['nama'] as String,
    namaWali: map['nama_wali'] as String,
    noWaWali: map['no_wa_wali'] as String?,
    levelBacaan: map['level_bacaan'] as String,
    nilaiTajwidTerakhir: map['nilai_tajwid_terakhir'] as String,
    catatanRapor: map['catatan_rapor'] as String?,
    kodeAksesRapor: map['kode_akses_rapor'] as String,
    pinRapor: map['pin_rapor'] as String?,
    statusInfaq: StatusInfaq.fromDb(map['status_infaq'] as String?),
    nominalInfaqKhusus: map['nominal_infaq_khusus'] as int?,
    kodeUnikInfaq: map['kode_unik_infaq'] as int?,
    isActive: map['is_active'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'uuid': uuid,
    'nama': nama,
    'nama_wali': namaWali,
    'no_wa_wali': noWaWali,
    'level_bacaan': levelBacaan,
    'nilai_tajwid_terakhir': nilaiTajwidTerakhir,
    'catatan_rapor': catatanRapor,
    'kode_akses_rapor': kodeAksesRapor,
    'pin_rapor': pinRapor,
    'status_infaq': statusInfaq.toDb,
    'nominal_infaq_khusus': nominalInfaqKhusus,
    'kode_unik_infaq': kodeUnikInfaq,
    'is_active': isActive,
  };

  Santri copyWith({
    Object? id = _unset,
    String? uuid,
    String? nama,
    String? namaWali,
    Object? noWaWali = _unset,
    String? levelBacaan,
    String? nilaiTajwidTerakhir,
    Object? catatanRapor = _unset,
    String? kodeAksesRapor,
    Object? pinRapor = _unset,
    StatusInfaq? statusInfaq,
    Object? nominalInfaqKhusus = _unset,
    Object? kodeUnikInfaq = _unset,
    int? isActive,
  }) => Santri(
    id: identical(id, _unset) ? this.id : id as int?,
    uuid: uuid ?? this.uuid,
    nama: nama ?? this.nama,
    namaWali: namaWali ?? this.namaWali,
    noWaWali: identical(noWaWali, _unset)
        ? this.noWaWali
        : noWaWali as String?,
    levelBacaan: levelBacaan ?? this.levelBacaan,
    nilaiTajwidTerakhir: nilaiTajwidTerakhir ?? this.nilaiTajwidTerakhir,
    catatanRapor: identical(catatanRapor, _unset)
        ? this.catatanRapor
        : catatanRapor as String?,
    kodeAksesRapor: kodeAksesRapor ?? this.kodeAksesRapor,
    pinRapor: identical(pinRapor, _unset) ? this.pinRapor : pinRapor as String?,
    statusInfaq: statusInfaq ?? this.statusInfaq,
    nominalInfaqKhusus: identical(nominalInfaqKhusus, _unset)
        ? this.nominalInfaqKhusus
        : nominalInfaqKhusus as int?,
    kodeUnikInfaq: identical(kodeUnikInfaq, _unset)
        ? this.kodeUnikInfaq
        : kodeUnikInfaq as int?,
    isActive: isActive ?? this.isActive,
  );
}
