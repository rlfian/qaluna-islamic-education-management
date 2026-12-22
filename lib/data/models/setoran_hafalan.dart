import 'enums.dart';

const Object _unset = Object();

/// Model untuk tabel `setoran_hafalan`.
class SetoranHafalan {
  const SetoranHafalan({
    this.id,
    required this.syncUuid,
    required this.santriId,
    this.ustadzId,
    required this.tanggalWaktu,
    required this.metodeBacaan,
    this.nomorSurat,
    required this.suratAtauJilid,
    this.ayatMulai,
    this.ayatSelesai,
    required this.ayatAtauHalaman,
    this.isLulusTasmi = 0,
    required this.nilaiKelancaran,
    required this.nilaiTajwid,
    this.catatanUstadz,
    this.audioPath,
    this.statusVerifikasi = StatusVerifikasiSetoran.verified,
    required this.pencatatNama,
    this.waTerkirim = 0,
  });

  final int? id;
  final String syncUuid;
  final int santriId;
  final int? ustadzId;
  final String tanggalWaktu;
  final String metodeBacaan;
  final int? nomorSurat;
  final String suratAtauJilid;
  final int? ayatMulai;
  final int? ayatSelesai;
  final String ayatAtauHalaman;
  final int isLulusTasmi;
  final String nilaiKelancaran;
  final String nilaiTajwid;
  final String? catatanUstadz;
  final String? audioPath;
  final StatusVerifikasiSetoran statusVerifikasi;
  final String pencatatNama;
  final int waTerkirim;

  factory SetoranHafalan.fromMap(Map<String, Object?> map) =>
      SetoranHafalan(
        id: map['id'] as int?,
        syncUuid: map['sync_uuid'] as String,
        santriId: map['santri_id'] as int,
        ustadzId: map['ustadz_id'] as int?,
        tanggalWaktu: map['tanggal_waktu'] as String,
        metodeBacaan: map['metode_bacaan'] as String,
        nomorSurat: map['nomor_surat'] as int?,
        suratAtauJilid: map['surat_atau_jilid'] as String,
        ayatMulai: map['ayat_mulai'] as int?,
        ayatSelesai: map['ayat_selesai'] as int?,
        ayatAtauHalaman: map['ayat_atau_halaman'] as String,
        isLulusTasmi: map['is_lulus_tasmi'] as int,
        nilaiKelancaran: map['nilai_kelancaran'] as String,
        nilaiTajwid: map['nilai_tajwid'] as String,
        catatanUstadz: map['catatan_ustadz'] as String?,
        audioPath: map['audio_path'] as String?,
        statusVerifikasi: StatusVerifikasiSetoran.fromDb(
          map['status_verifikasi'] as String?,
        ),
        pencatatNama: map['pencatat_nama'] as String,
        waTerkirim: map['wa_terkirim'] as int,
      );

  Map<String, Object?> toMap() => {
    'id': id,
    'sync_uuid': syncUuid,
    'santri_id': santriId,
    'ustadz_id': ustadzId,
    'tanggal_waktu': tanggalWaktu,
    'metode_bacaan': metodeBacaan,
    'nomor_surat': nomorSurat,
    'surat_atau_jilid': suratAtauJilid,
    'ayat_mulai': ayatMulai,
    'ayat_selesai': ayatSelesai,
    'ayat_atau_halaman': ayatAtauHalaman,
    'is_lulus_tasmi': isLulusTasmi,
    'nilai_kelancaran': nilaiKelancaran,
    'nilai_tajwid': nilaiTajwid,
    'catatan_ustadz': catatanUstadz,
    'audio_path': audioPath,
    'status_verifikasi': statusVerifikasi.toDb,
    'pencatat_nama': pencatatNama,
    'wa_terkirim': waTerkirim,
  };

  SetoranHafalan copyWith({
    Object? id = _unset,
    String? syncUuid,
    int? santriId,
    Object? ustadzId = _unset,
    String? tanggalWaktu,
    String? metodeBacaan,
    Object? nomorSurat = _unset,
    String? suratAtauJilid,
    Object? ayatMulai = _unset,
    Object? ayatSelesai = _unset,
    String? ayatAtauHalaman,
    int? isLulusTasmi,
    String? nilaiKelancaran,
    String? nilaiTajwid,
    Object? catatanUstadz = _unset,
    Object? audioPath = _unset,
    StatusVerifikasiSetoran? statusVerifikasi,
    String? pencatatNama,
    int? waTerkirim,
  }) => SetoranHafalan(
    id: identical(id, _unset) ? this.id : id as int?,
    syncUuid: syncUuid ?? this.syncUuid,
    santriId: santriId ?? this.santriId,
    ustadzId: identical(ustadzId, _unset) ? this.ustadzId : ustadzId as int?,
    tanggalWaktu: tanggalWaktu ?? this.tanggalWaktu,
    metodeBacaan: metodeBacaan ?? this.metodeBacaan,
    nomorSurat: identical(nomorSurat, _unset)
        ? this.nomorSurat
        : nomorSurat as int?,
    suratAtauJilid: suratAtauJilid ?? this.suratAtauJilid,
    ayatMulai: identical(ayatMulai, _unset) ? this.ayatMulai : ayatMulai as int?,
    ayatSelesai: identical(ayatSelesai, _unset)
        ? this.ayatSelesai
        : ayatSelesai as int?,
    ayatAtauHalaman: ayatAtauHalaman ?? this.ayatAtauHalaman,
    isLulusTasmi: isLulusTasmi ?? this.isLulusTasmi,
    nilaiKelancaran: nilaiKelancaran ?? this.nilaiKelancaran,
    nilaiTajwid: nilaiTajwid ?? this.nilaiTajwid,
    catatanUstadz: identical(catatanUstadz, _unset)
        ? this.catatanUstadz
        : catatanUstadz as String?,
    audioPath: identical(audioPath, _unset)
        ? this.audioPath
        : audioPath as String?,
    statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
    pencatatNama: pencatatNama ?? this.pencatatNama,
    waTerkirim: waTerkirim ?? this.waTerkirim,
  );
}
