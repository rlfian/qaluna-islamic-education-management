class SurahMeta {
  final int nomor;
  final String nama;
  final int jumlahAyat;
  final int juzAwal;
  final int juzAkhir;

  const SurahMeta(
    this.nomor,
    this.nama,
    this.jumlahAyat,
    this.juzAwal,
    this.juzAkhir,
  );
}

abstract final class KurikulumMateri {
  static const List<String> metodeUtama = [
    'IQRO',
    'UMMI',
    'TILAWATI',
    'QIRAATI',
    'YANBUA',
    'LAINNYA',
  ];

  static const List<String> semuaMetodeSetoran = [
    'IQRO',
    'UMMI',
    'TILAWATI',
    'QIRAATI',
    'YANBUA',
    'TADARUS_ALQURAN',
    'TAHFIDZ_BARU',
    'MURAJAAH',
    'DOA_HARIAN',
    'HADITS',
    'PRAKTIK_IBADAH',
  ];

  static const List<String> nilaiKelancaran = ['LANCAR', 'CUKUP', 'ULANG'];
  static const List<String> nilaiTajwid = ['A', 'A-', 'B+', 'B', 'C'];

  static bool isQuranHafalan(String metode) =>
      metode == 'TAHFIDZ_BARU' || metode == 'MURAJAAH';

  static bool isQuranAyatBased(String metode) =>
      metode == 'TAHFIDZ_BARU' ||
      metode == 'MURAJAAH' ||
      metode == 'TADARUS_ALQURAN';

  /// Reading from the mushaf counted in pages: tadarus without a surah number.
  static bool perHalamanMushaf(Map<String, Object?> setoran) =>
      setoran['metode_bacaan'] == 'TADARUS_ALQURAN' && setoran['nomor_surat'] == null;

  static bool perAyat(Map<String, Object?> setoran) =>
      isQuranAyatBased(setoran['metode_bacaan'] as String? ?? '') && !perHalamanMushaf(setoran);

  /// Prayers, hadith and worship practice: learned whole, without a page.
  static bool isMateriLepas(String metode) =>
      metode == 'DOA_HARIAN' || metode == 'HADITS' || metode == 'PRAKTIK_IBADAH';

  static String labelMetode(String metode) {
    return switch (metode) {
      'IQRO' => 'Iqro',
      'UMMI' => 'Ummi',
      'TILAWATI' => 'Tilawati',
      'QIRAATI' => 'Qiraati',
      'YANBUA' => "Yanbu'a",
      'TADARUS_ALQURAN' => "Tadarus Al-Qur'an",
      'TAHFIDZ_BARU' => 'Hafalan baru',
      'MURAJAAH' => 'Murajaah',
      'DOA_HARIAN' => 'Doa harian',
      'HADITS' => 'Hadits',
      'PRAKTIK_IBADAH' => 'Praktik ibadah',
      _ => metode,
    };
  }

  static const List<String> daftarDoaHarian = [
    'Doa Sebelum Tidur',
    'Doa Bangun Tidur',
    'Doa Masuk Kamar Mandi',
    'Doa Keluar Kamar Mandi',
    'Doa Sebelum Makan',
    'Doa Sesudah Makan',
    'Doa Kedua Orang Tua',
    'Doa Masuk Masjid',
    'Doa Keluar Masjid',
    'Doa Kebaikan Dunia Akhirat',
  ];

  static const List<String> daftarHadits = [
    'Hadits Niat',
    'Hadits Kebersihan',
    'Hadits Senyum Sedekah',
    'Hadits Kasih Sayang',
    'Hadits Belajar Al-Qur\'an',
    'Hadits Akhlak Mulia',
  ];

  static const List<String> daftarPraktikIbadah = [
    'Tata Cara Wudhu',
    'Bacaan Sholat Fardhu',
    'Gerakan Sholat Tertib',
    'Adzan & Iqamah',
    'Dzikir Setelah Sholat',
  ];
}

abstract final class SurahLookup {
  static const List<SurahMeta> all = [
    SurahMeta(1, 'Al-Fatihah', 7, 1, 1),
    SurahMeta(2, 'Al-Baqarah', 286, 1, 3),
    SurahMeta(3, 'Ali Imran', 200, 3, 4),
    SurahMeta(4, 'An-Nisa', 176, 4, 6),
    SurahMeta(5, 'Al-Maidah', 120, 6, 7),
    SurahMeta(6, 'Al-An\'am', 165, 7, 8),
    SurahMeta(7, 'Al-A\'raf', 206, 8, 9),
    SurahMeta(8, 'Al-Anfal', 75, 9, 10),
    SurahMeta(9, 'At-Taubah', 129, 10, 11),
    SurahMeta(10, 'Yunus', 109, 11, 11),
    SurahMeta(11, 'Hud', 123, 11, 12),
    SurahMeta(12, 'Yusuf', 111, 12, 13),
    SurahMeta(13, 'Ar-Ra\'d', 43, 13, 13),
    SurahMeta(14, 'Ibrahim', 52, 13, 13),
    SurahMeta(15, 'Al-Hijr', 99, 14, 14),
    SurahMeta(16, 'An-Nahl', 128, 14, 14),
    SurahMeta(17, 'Al-Isra', 111, 15, 15),
    SurahMeta(18, 'Al-Kahfi', 110, 15, 16),
    SurahMeta(19, 'Maryam', 98, 16, 16),
    SurahMeta(20, 'Taha', 135, 16, 16),
    SurahMeta(21, 'Al-Anbiya', 112, 17, 17),
    SurahMeta(22, 'Al-Hajj', 78, 17, 17),
    SurahMeta(23, 'Al-Mu\'minun', 118, 18, 18),
    SurahMeta(24, 'An-Nur', 64, 18, 18),
    SurahMeta(25, 'Al-Furqan', 77, 18, 19),
    SurahMeta(26, 'Asy-Syu\'ara', 227, 19, 19),
    SurahMeta(27, 'An-Naml', 93, 19, 20),
    SurahMeta(28, 'Al-Qasas', 88, 20, 20),
    SurahMeta(29, 'Al-Ankabut', 69, 20, 21),
    SurahMeta(30, 'Ar-Rum', 60, 21, 21),
    SurahMeta(31, 'Luqman', 34, 21, 21),
    SurahMeta(32, 'As-Sajdah', 30, 21, 21),
    SurahMeta(33, 'Al-Ahzab', 73, 21, 22),
    SurahMeta(34, 'Saba', 54, 22, 22),
    SurahMeta(35, 'Fatir', 45, 22, 22),
    SurahMeta(36, 'Yasin', 83, 22, 23),
    SurahMeta(37, 'As-Saffat', 182, 23, 23),
    SurahMeta(38, 'Sad', 88, 23, 23),
    SurahMeta(39, 'Az-Zumar', 75, 23, 24),
    SurahMeta(40, 'Ghafir', 85, 24, 24),
    SurahMeta(41, 'Fussilat', 54, 24, 25),
    SurahMeta(42, 'Asy-Syura', 53, 25, 25),
    SurahMeta(43, 'Az-Zukhruf', 89, 25, 25),
    SurahMeta(44, 'Ad-Dukhan', 59, 25, 25),
    SurahMeta(45, 'Al-Jasiyah', 37, 25, 25),
    SurahMeta(46, 'Al-Ahqaf', 35, 26, 26),
    SurahMeta(47, 'Muhammad', 38, 26, 26),
    SurahMeta(48, 'Al-Fath', 29, 26, 26),
    SurahMeta(49, 'Al-Hujurat', 18, 26, 26),
    SurahMeta(50, 'Qaf', 45, 26, 26),
    SurahMeta(51, 'Az-Zariyat', 60, 26, 27),
    SurahMeta(52, 'At-Tur', 49, 27, 27),
    SurahMeta(53, 'An-Najm', 62, 27, 27),
    SurahMeta(54, 'Al-Qamar', 55, 27, 27),
    SurahMeta(55, 'Ar-Rahman', 78, 27, 27),
    SurahMeta(56, 'Al-Waqi\'ah', 96, 27, 27),
    SurahMeta(57, 'Al-Hadid', 29, 27, 27),
    SurahMeta(58, 'Al-Mujadalah', 22, 28, 28),
    SurahMeta(59, 'Al-Hasyr', 24, 28, 28),
    SurahMeta(60, 'Al-Mumtahanah', 13, 28, 28),
    SurahMeta(61, 'As-Saff', 14, 28, 28),
    SurahMeta(62, 'Al-Jumu\'ah', 11, 28, 28),
    SurahMeta(63, 'Al-Munafiqun', 11, 28, 28),
    SurahMeta(64, 'At-Tagabun', 18, 28, 28),
    SurahMeta(65, 'At-Talaq', 12, 28, 28),
    SurahMeta(66, 'At-Tahrim', 12, 28, 28),
    SurahMeta(67, 'Al-Mulk', 30, 29, 29),
    SurahMeta(68, 'Al-Qalam', 52, 29, 29),
    SurahMeta(69, 'Al-Haqqah', 52, 29, 29),
    SurahMeta(70, 'Al-Ma\'arij', 44, 29, 29),
    SurahMeta(71, 'Nuh', 28, 29, 29),
    SurahMeta(72, 'Al-Jinn', 28, 29, 29),
    SurahMeta(73, 'Al-Muzzammil', 20, 29, 29),
    SurahMeta(74, 'Al-Muddassir', 56, 29, 29),
    SurahMeta(75, 'Al-Qiyamah', 40, 29, 29),
    SurahMeta(76, 'Al-Insan', 31, 29, 29),
    SurahMeta(77, 'Al-Mursalat', 50, 29, 29),
    SurahMeta(78, 'An-Naba', 40, 30, 30),
    SurahMeta(79, 'An-Nazi\'at', 46, 30, 30),
    SurahMeta(80, 'Abasa', 42, 30, 30),
    SurahMeta(81, 'At-Takwir', 29, 30, 30),
    SurahMeta(82, 'Al-Infitar', 19, 30, 30),
    SurahMeta(83, 'Al-Mutaffifin', 36, 30, 30),
    SurahMeta(84, 'Al-Insyiqaq', 25, 30, 30),
    SurahMeta(85, 'Al-Buruj', 22, 30, 30),
    SurahMeta(86, 'At-Tariq', 17, 30, 30),
    SurahMeta(87, 'Al-A\'la', 19, 30, 30),
    SurahMeta(88, 'Al-Ghasyiyah', 26, 30, 30),
    SurahMeta(89, 'Al-Fajr', 30, 30, 30),
    SurahMeta(90, 'Al-Balad', 20, 30, 30),
    SurahMeta(91, 'Asy-Syams', 15, 30, 30),
    SurahMeta(92, 'Al-Lail', 21, 30, 30),
    SurahMeta(93, 'Ad-Duha', 11, 30, 30),
    SurahMeta(94, 'Asy-Syarh', 8, 30, 30),
    SurahMeta(95, 'At-Tin', 8, 30, 30),
    SurahMeta(96, 'Al-\'Alaq', 19, 30, 30),
    SurahMeta(97, 'Al-Qadr', 5, 30, 30),
    SurahMeta(98, 'Al-Bayyinah', 8, 30, 30),
    SurahMeta(99, 'Az-Zalzalah', 8, 30, 30),
    SurahMeta(100, 'Al-\'Adiyat', 11, 30, 30),
    SurahMeta(101, 'Al-Qari\'ah', 11, 30, 30),
    SurahMeta(102, 'At-Takasur', 8, 30, 30),
    SurahMeta(103, 'Al-\'Asr', 3, 30, 30),
    SurahMeta(104, 'Al-Humazah', 9, 30, 30),
    SurahMeta(105, 'Al-Fil', 5, 30, 30),
    SurahMeta(106, 'Quraisy', 4, 30, 30),
    SurahMeta(107, 'Al-Ma\'un', 7, 30, 30),
    SurahMeta(108, 'Al-Kausar', 3, 30, 30),
    SurahMeta(109, 'Al-Kafirun', 6, 30, 30),
    SurahMeta(110, 'An-Nasr', 3, 30, 30),
    SurahMeta(111, 'Al-Lahab', 5, 30, 30),
    SurahMeta(112, 'Al-Ikhlas', 4, 30, 30),
    SurahMeta(113, 'Al-Falaq', 5, 30, 30),
    SurahMeta(114, 'An-Nas', 6, 30, 30),
  ];

  static List<SurahMeta> get juz30 =>
      all.where((s) => s.nomor >= 78).toList(growable: false);

  static SurahMeta? byNomor(int nomor) {
    if (nomor < 1 || nomor > 114) return null;
    return all[nomor - 1];
  }

  static SurahMeta? byName(String name) {
    final norm = name.trim().toLowerCase();
    for (final s in all) {
      if (s.nama.toLowerCase() == norm) return s;
    }
    return null;
  }
}
