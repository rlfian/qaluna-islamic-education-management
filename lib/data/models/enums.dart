enum QalunaRole {
  kepala('kepala'),
  ustadz('ustadz'),
  wali('wali'),
  mentor('mentor'),
  unknown('UNKNOWN');

  const QalunaRole(this.toDb);

  final String toDb;

  static QalunaRole fromDb(String? value) {
    for (final role in values) {
      if (role.toDb == value) return role;
    }
    return unknown;
  }
}

enum StatusPresensi {
  hadir('HADIR'),
  izin('IZIN'),
  sakit('SAKIT'),
  alfa('ALFA'),
  unknown('UNKNOWN');

  const StatusPresensi(this.toDb);

  final String toDb;

  static StatusPresensi fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum StatusVerifikasiSetoran {
  draft('DRAFT'),
  verified('VERIFIED'),
  rejected('REJECTED'),
  unknown('UNKNOWN');

  const StatusVerifikasiSetoran(this.toDb);

  final String toDb;

  static StatusVerifikasiSetoran fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum StatusHafalan {
  belum('BELUM'),
  proses('PROSES'),
  lulusTasmi('LULUS_TASMI'),
  unknown('UNKNOWN');

  const StatusHafalan(this.toDb);

  final String toDb;

  static StatusHafalan fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum StatusPembayaran {
  belumDikirim('BELUM_DIKIRIM'),
  terkirim('TERKIRIM'),
  lunas('LUNAS'),
  unknown('UNKNOWN');

  const StatusPembayaran(this.toDb);

  final String toDb;

  static StatusPembayaran fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum StatusKehadiranUstadz {
  hadir('HADIR'),
  izin('IZIN'),
  libur('LIBUR'),
  unknown('UNKNOWN');

  const StatusKehadiranUstadz(this.toDb);

  final String toDb;

  static StatusKehadiranUstadz fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum StatusInfaq {
  reguler('REGULER'),
  subsidi('SUBSIDI'),
  bebasInfaq('BEBAS_INFAQ'),
  unknown('UNKNOWN');

  const StatusInfaq(this.toDb);

  final String toDb;

  static StatusInfaq fromDb(String? value) {
    for (final status in values) {
      if (status.toDb == value) return status;
    }
    return unknown;
  }
}

enum JenisKas {
  masuk('MASUK'),
  keluar('KELUAR'),
  unknown('UNKNOWN');

  const JenisKas(this.toDb);

  final String toDb;

  static JenisKas fromDb(String? value) {
    for (final jenis in values) {
      if (jenis.toDb == value) return jenis;
    }
    return unknown;
  }
}
