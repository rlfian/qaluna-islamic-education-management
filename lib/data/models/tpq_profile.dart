const Object _unset = Object();

/// Model untuk tabel `tpq_profile`.
class TpqProfile {
  const TpqProfile({
    this.id = 1,
    required this.namaTpq,
    this.kodeTpq,
    this.namaKepalaTpq,
    this.ttdImagePath,
    this.alamat,
    this.metodeBacaanDefault = 'IQRO',
    this.nominalInfaqDefault = 0,
    this.qrisMode = 'STATIS',
    this.qrisStaticPayload,
    this.qrisImagePath,
    this.templateWaSetoran,
    this.templateWaInfaq,
    this.audioRetentionDays = 30,
    this.appLockEnabled = 0,
    this.raporAppsScriptUrl,
    this.raporApiSecret,
  });

  final int id;
  final String? kodeTpq;
  final String namaTpq;
  final String? namaKepalaTpq;
  final String? ttdImagePath;
  final String? alamat;
  final String metodeBacaanDefault;
  final int nominalInfaqDefault;
  final String qrisMode;
  final String? qrisStaticPayload;
  final String? qrisImagePath;
  final String? templateWaSetoran;
  final String? templateWaInfaq;
  final int audioRetentionDays;
  final int appLockEnabled;
  final String? raporAppsScriptUrl;
  final String? raporApiSecret;

  factory TpqProfile.fromMap(Map<String, Object?> map) => TpqProfile(
    id: map['id'] as int,
    kodeTpq: map['kode_tpq'] as String?,
    namaTpq: map['nama_tpq'] as String,
    namaKepalaTpq: map['nama_kepala_tpq'] as String?,
    ttdImagePath: map['ttd_image_path'] as String?,
    alamat: map['alamat'] as String?,
    metodeBacaanDefault: map['metode_bacaan_default'] as String,
    nominalInfaqDefault: map['nominal_infaq_default'] as int,
    qrisMode: map['qris_mode'] as String,
    qrisStaticPayload: map['qris_static_payload'] as String?,
    qrisImagePath: map['qris_image_path'] as String?,
    templateWaSetoran: map['template_wa_setoran'] as String?,
    templateWaInfaq: map['template_wa_infaq'] as String?,
    audioRetentionDays: map['audio_retention_days'] as int,
    appLockEnabled: map['app_lock_enabled'] as int,
    raporAppsScriptUrl: map['rapor_apps_script_url'] as String?,
    raporApiSecret: map['rapor_api_secret'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'kode_tpq': kodeTpq,
    'nama_tpq': namaTpq,
    'nama_kepala_tpq': namaKepalaTpq,
    'ttd_image_path': ttdImagePath,
    'alamat': alamat,
    'metode_bacaan_default': metodeBacaanDefault,
    'nominal_infaq_default': nominalInfaqDefault,
    'qris_mode': qrisMode,
    'qris_static_payload': qrisStaticPayload,
    'qris_image_path': qrisImagePath,
    'template_wa_setoran': templateWaSetoran,
    'template_wa_infaq': templateWaInfaq,
    'audio_retention_days': audioRetentionDays,
    'app_lock_enabled': appLockEnabled,
    'rapor_apps_script_url': raporAppsScriptUrl,
    'rapor_api_secret': raporApiSecret,
  };

  TpqProfile copyWith({
    int? id,
    Object? kodeTpq = _unset,
    String? namaTpq,
    Object? namaKepalaTpq = _unset,
    Object? ttdImagePath = _unset,
    Object? alamat = _unset,
    String? metodeBacaanDefault,
    int? nominalInfaqDefault,
    String? qrisMode,
    Object? qrisStaticPayload = _unset,
    Object? qrisImagePath = _unset,
    Object? templateWaSetoran = _unset,
    Object? templateWaInfaq = _unset,
    int? audioRetentionDays,
    int? appLockEnabled,
    Object? raporAppsScriptUrl = _unset,
    Object? raporApiSecret = _unset,
  }) => TpqProfile(
    id: id ?? this.id,
    kodeTpq: identical(kodeTpq, _unset) ? this.kodeTpq : kodeTpq as String?,
    namaTpq: namaTpq ?? this.namaTpq,
    namaKepalaTpq: identical(namaKepalaTpq, _unset)
        ? this.namaKepalaTpq
        : namaKepalaTpq as String?,
    ttdImagePath: identical(ttdImagePath, _unset)
        ? this.ttdImagePath
        : ttdImagePath as String?,
    alamat: identical(alamat, _unset) ? this.alamat : alamat as String?,
    metodeBacaanDefault: metodeBacaanDefault ?? this.metodeBacaanDefault,
    nominalInfaqDefault: nominalInfaqDefault ?? this.nominalInfaqDefault,
    qrisMode: qrisMode ?? this.qrisMode,
    qrisStaticPayload: identical(qrisStaticPayload, _unset)
        ? this.qrisStaticPayload
        : qrisStaticPayload as String?,
    qrisImagePath: identical(qrisImagePath, _unset)
        ? this.qrisImagePath
        : qrisImagePath as String?,
    templateWaSetoran: identical(templateWaSetoran, _unset)
        ? this.templateWaSetoran
        : templateWaSetoran as String?,
    templateWaInfaq: identical(templateWaInfaq, _unset)
        ? this.templateWaInfaq
        : templateWaInfaq as String?,
    audioRetentionDays: audioRetentionDays ?? this.audioRetentionDays,
    appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    raporAppsScriptUrl: identical(raporAppsScriptUrl, _unset)
        ? this.raporAppsScriptUrl
        : raporAppsScriptUrl as String?,
    raporApiSecret: identical(raporApiSecret, _unset)
        ? this.raporApiSecret
        : raporApiSecret as String?,
  );
}
