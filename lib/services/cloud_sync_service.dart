import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'tpq_repository.dart';

class CloudMembership {
  final String tpqId;
  final String kodeTpq;
  final String namaTpq;
  final String role;
  final String displayName;

  /// Cloud santri id (role `wali`): the child this account may see.
  final String? santriId;

  /// Cloud ustadz id (role `ustadz`): the teacher record this account is.
  final String? ustadzId;

  const CloudMembership({
    required this.tpqId,
    required this.kodeTpq,
    required this.namaTpq,
    required this.role,
    required this.displayName,
    this.santriId,
    this.ustadzId,
  });
}

/// Result of a join / register RPC call.
class CloudActionResult {
  final bool ok;
  final String? message;
  final String? kodeTpq;
  final String? namaTpq;

  /// No TPQ has the code that was entered.
  final bool kodeSalah;

  const CloudActionResult({required this.ok, this.message, this.kodeTpq, this.namaTpq, this.kodeSalah = false});
}

/// Optional Supabase + Google Sign-In Multi-Tenant Cloud Service.
/// Activates automatically when SUPABASE_URL & SUPABASE_ANON_KEY are provided via --dart-define.
///
/// Roles:
///  * `kepala` owns the TPQ: pushes everything, pulls setoran made on other devices.
///  * `ustadz` / `mentor` mirror the roster from the cloud and push their own setoran.
///  * `wali` mirrors only their own child(ren) (enforced by RLS) and never pushes.
class CloudSyncService {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static const String googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static bool _ready = false;

  /// iOS needs its own OAuth client; without one the native SDK cannot sign in.
  static bool get isGoogleSignInAvailable =>
      googleWebClientId.isNotEmpty &&
      (defaultTargetPlatform != TargetPlatform.iOS || googleIosClientId.isNotEmpty);

  static GoogleSignIn _googleSignIn() => GoogleSignIn(
        scopes: const ['email', 'profile'],
        clientId: defaultTargetPlatform == TargetPlatform.iOS && googleIosClientId.isNotEmpty
            ? googleIosClientId
            : null,
        serverClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
      );

  static bool get isConfigured => _ready;

  /// False only for a build made without the Supabase settings.
  static bool get isCloudBuild => _ready || supabaseUrl.isNotEmpty;

  /// Lets a test point the app at its own Supabase instance.
  @visibleForTesting
  static set readyForTesting(bool value) => _ready = value;

  static bool get isLoggedIn =>
      isConfigured && (client?.auth.currentUser != null);

  static Future<void> initializeIfConfigured() async {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) return;
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      _ready = true;
    } catch (e) {
      debugPrint('Cloud init failed, continuing offline: $e');
    }
  }

  static SupabaseClient? get client =>
      isConfigured ? Supabase.instance.client : null;

  /// Signs in with Google OAuth (native picker -> Supabase ID token).
  static Future<User?> signInWithGoogle() async {
    final supa = client;
    if (supa == null) {
      throw StateError(
        'Konfigurasi Cloud Supabase belum diisi pada build ini. Gunakan mode perangkat lokal atau isi SUPABASE_URL & SUPABASE_ANON_KEY.',
      );
    }
    if (!isGoogleSignInAvailable) {
      throw StateError('Login Google belum aktif pada build ini. Gunakan email.');
    }
    final googleUser = await _googleSignIn().signIn();
    if (googleUser == null) return null;
    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) {
      throw StateError('Token ID Google tidak tersedia.');
    }
    final res = await supa.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: googleAuth.accessToken,
    );
    return res.user;
  }

  /// Name from the Google profile, or the first part of the email address.
  static String? get accountName {
    final user = client?.auth.currentUser;
    if (user == null) return null;
    final name = (user.userMetadata?['full_name'] ?? user.userMetadata?['name']) as String?;
    if (name != null && name.trim().isNotEmpty) return name.trim();
    return user.email?.split('@').first;
  }

  static Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut().timeout(const Duration(seconds: 3));
    } catch (_) {}
    final supa = client;
    if (supa != null) {
      // The local session is cleared first; offline, only the server call fails.
      try {
        await supa.auth.signOut().timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('Cloud sign-out: $e');
      }
    }
  }

  // ==================== MEMBERSHIP ====================

  /// All TPQs & roles linked to the signed-in account via `tpq_memberships`.
  static Future<List<CloudMembership>> fetchMembershipsForCurrentUser() async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null) return const [];

    final rows = await supa
        .from('tpq_memberships')
        .select(
            'tpq_id, role, display_name, santri_id, ustadz_id, tpq_institutions(kode_tpq, nama_tpq)')
        .eq('user_id', user.id);

    return (rows as List<dynamic>).map((raw) {
      final m = raw as Map<String, dynamic>;
      final inst = m['tpq_institutions'] as Map<String, dynamic>? ?? const {};
      return CloudMembership(
        tpqId: m['tpq_id'] as String,
        kodeTpq: (inst['kode_tpq'] as String?) ?? '',
        namaTpq: (inst['nama_tpq'] as String?) ?? 'TPQ Digital',
        role: m['role'] as String,
        displayName: (m['display_name'] as String?) ?? (user.email ?? 'Pengguna'),
        santriId: m['santri_id'] as String?,
        ustadzId: m['ustadz_id'] as String?,
      );
    }).toList();
  }

  static String _friendlyError(String? code) => switch (code) {
        'BELUM_LOGIN' => 'Silakan masuk dengan akun Google terlebih dahulu.',
        'PERAN_TIDAK_VALID' => 'Pilih peran Ustadz atau Wali Santri.',
        'TERLALU_BANYAK_PERCOBAAN' =>
          'Terlalu banyak percobaan gagal. Coba lagi dalam 1 jam.',
        'NOMOR_WA_TIDAK_VALID' => 'Nomor WhatsApp tidak valid. Contoh: 081234567890.',
        'KODE_TIDAK_DITEMUKAN' =>
          'Kode Lembaga tidak ditemukan. Periksa kembali kode dari Kepala TPQ, atau minta Kepala TPQ masuk Google di HP-nya agar data TPQ tersimpan ke cloud.',
        'NOMOR_TIDAK_TERDAFTAR' =>
          'Nomor WhatsApp ini belum terdaftar di TPQ tersebut. Minta Kepala TPQ mencatat nomor WA Anda di data Ustadz / data Santri, lalu coba lagi.',
        'KODE_TERPAKAI' => 'Kode Lembaga ini sudah dipakai TPQ lain.',
        'DATA_TIDAK_LENGKAP' => 'Nama TPQ dan Kode Lembaga wajib diisi.',
        _ => 'Terjadi kesalahan cloud ($code).',
      };

  /// Ustadz / Wali join an existing TPQ with its Kode Lembaga + the WhatsApp
  /// number the Kepala registered for them.
  static Future<CloudActionResult> joinTpq({
    required String kodeTpq,
    required String role,
    required String noWa,
  }) async {
    final supa = client;
    if (supa == null || supa.auth.currentUser == null) {
      return CloudActionResult(ok: false, message: _friendlyError('BELUM_LOGIN'));
    }
    final res = await supa.rpc('join_tpq', params: {
      'p_kode': kodeTpq.trim().toUpperCase(),
      'p_role': role,
      'p_no_wa': noWa.trim(),
    }) as Map<String, dynamic>;
    if (res['ok'] != true) {
      return CloudActionResult(
        ok: false,
        message: _friendlyError(res['error'] as String?),
        kodeSalah: res['error'] == 'KODE_TIDAK_DITEMUKAN',
      );
    }
    return CloudActionResult(
      ok: true,
      kodeTpq: res['kode_tpq'] as String?,
      namaTpq: res['nama_tpq'] as String?,
    );
  }

  /// Registers (or re-claims, for its creator) a TPQ and links the current user as `kepala`.
  static Future<CloudActionResult> registerTpq({
    required String kodeTpq,
    required String namaTpq,
    String? namaKepala,
    String? alamat,
    String metodeDefault = 'IQRO',
    int nominalInfaqDefault = 0,
  }) async {
    final supa = client;
    if (supa == null || supa.auth.currentUser == null) {
      return CloudActionResult(ok: false, message: _friendlyError('BELUM_LOGIN'));
    }
    final res = await supa.rpc('register_tpq', params: {
      'p_kode': kodeTpq.trim().toUpperCase(),
      'p_nama': namaTpq.trim(),
      'p_nama_kepala': namaKepala?.trim(),
      'p_alamat': alamat?.trim(),
      'p_metode': metodeDefault,
      'p_infaq': nominalInfaqDefault,
    }) as Map<String, dynamic>;
    if (res['ok'] != true) {
      return CloudActionResult(ok: false, message: _friendlyError(res['error'] as String?));
    }
    return CloudActionResult(
      ok: true,
      kodeTpq: res['kode_tpq'] as String?,
      namaTpq: res['nama_tpq'] as String?,
    );
  }

  /// Backwards-compatible wrapper used by the setup wizard.
  static Future<CloudMembership?> registerNewTpqInCloud({
    required String kodeTpq,
    required String namaTpq,
    String? namaKepala,
    String? alamat,
    String metodeDefault = 'IQRO',
    int nominalInfaqDefault = 0,
  }) async {
    final r = await registerTpq(
      kodeTpq: kodeTpq,
      namaTpq: namaTpq,
      namaKepala: namaKepala,
      alamat: alamat,
      metodeDefault: metodeDefault,
      nominalInfaqDefault: nominalInfaqDefault,
    );
    if (!r.ok) return null;
    final ms = await fetchMembershipsForCurrentUser();
    return ms.where((m) => m.kodeTpq == r.kodeTpq && m.role == 'kepala').firstOrNull;
  }

  /// Uploads a static QRIS image or TTD PNG to Supabase Storage (`qaluna-assets/{tpqId}/...`).
  static Future<String?> uploadAssetImage({
    required String tpqId,
    required String fileName,
    required File file,
  }) async {
    final supa = client;
    if (supa == null) return null;
    final storagePath = '$tpqId/$fileName';
    // A failed image must not stop santri, setoran and infaq from syncing.
    try {
      await supa.storage.from('qaluna-assets').upload(
            storagePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
    } catch (e) {
      debugPrint('CloudSync: upload $fileName failed: $e');
      return null;
    }
    return supa.storage.from('qaluna-assets').getPublicUrl(storagePath);
  }

  /// Email/Password Auth against Supabase (alternative to Google).
  static Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final supa = client;
    if (supa == null) {
      throw StateError('Konfigurasi Cloud Supabase belum aktif pada build ini.');
    }
    final res = await supa.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return res.user;
  }

  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final supa = client;
    if (supa == null) {
      throw StateError('Konfigurasi Cloud Supabase belum aktif pada build ini.');
    }
    return supa.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  // ==================== SYNC ENGINE ====================

  static Future<void> _chain = Future.value();
  static bool _pushQueued = false;

  /// Runs [task] after any running sync job finishes (push & pull never overlap).
  static Future<T> _serialized<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _chain = _chain.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static void syncLocalToCloudInBackground(TpqRepository repo) {
    if (!isLoggedIn || !otomatis || _pushQueued) return;
    _pushQueued = true;
    unawaited(_serialized(() async {
      _pushQueued = false;
      await _pushLocalToCloud(repo);
      await _catatSinkron();
    }).catchError((Object e) {
      debugPrint('CloudSync background error: $e');
    }));
  }

  /// Pushes local changes to Supabase according to this account's role in the local TPQ.
  static Future<void> syncLocalToCloud(TpqRepository repo) =>
      _serialized(() async {
        await _pushLocalToCloud(repo);
        await _catatSinkron();
      });

  static const _otomatisKey = 'qaluna_sinkron_otomatis';
  static const _terakhirKey = 'qaluna_sinkron_terakhir';

  /// Whether changes are sent to the other phones without being asked.
  static bool get otomatis => _otomatis;
  static bool _otomatis = true;

  static Future<void> muatPengaturan() async =>
      _otomatis = (await SharedPreferences.getInstance()).getBool(_otomatisKey) ?? true;

  static Future<void> aturOtomatis(bool value) async {
    _otomatis = value;
    await (await SharedPreferences.getInstance()).setBool(_otomatisKey, value);
  }

  static Future<void> _catatSinkron() async => (await SharedPreferences.getInstance())
      .setString(_terakhirKey, DateTime.now().toIso8601String());

  /// How many setoran wait on this phone because there is no internet, or null
  /// when the phone is online or not linked to the cloud. Replaceable in tests.
  static Future<int?> Function(TpqRepository repo) menungguInternet = _menungguInternet;

  static Future<int?> _menungguInternet(TpqRepository repo) async {
    if (!isLoggedIn) return null;
    try {
      final r = await InternetAddress.lookup(Uri.parse(supabaseUrl).host).timeout(const Duration(seconds: 3));
      if (r.isNotEmpty) return null;
    } catch (_) {}
    final sejak = (await SharedPreferences.getInstance()).getString(_terakhirKey) ?? '';
    final r = await repo.db.rawQuery(
      "SELECT COUNT(*) AS n FROM setoran_hafalan WHERE status_verifikasi = 'VERIFIED' AND tanggal_waktu > ?",
      [sejak],
    );
    return r.first['n'] as int;
  }

  /// Downloads cloud data for this account's TPQ into local SQLite.
  /// Returns the number of new setoran rows pulled.
  static Future<int> pullFromCloud(TpqRepository repo) =>
      _serialized(() => _pullCloudToLocal(repo));

  /// Membership rows of the current user for [kodeTpq].
  static Future<List<CloudMembership>> _membershipsFor(String kodeTpq) async {
    final all = await fetchMembershipsForCurrentUser();
    return all.where((m) => m.kodeTpq.toUpperCase() == kodeTpq.toUpperCase()).toList();
  }

  static Future<void> _pushLocalToCloud(TpqRepository repo) async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null) return;

    final profile = await repo.getProfile();
    if (profile == null) return;
    final kodeTpq = ((profile['kode_tpq'] as String?) ?? '').trim().toUpperCase();
    if (kodeTpq.isEmpty) return;

    var mine = await _membershipsFor(kodeTpq);
    if (mine.isEmpty) {
      // A device that owns a local TPQ with no cloud link yet: claim it as kepala.
      final reg = await registerTpq(
        kodeTpq: kodeTpq,
        namaTpq: (profile['nama_tpq'] as String?) ?? 'TPQ Digital',
        namaKepala: profile['nama_kepala_tpq'] as String?,
        alamat: profile['alamat'] as String?,
        metodeDefault: (profile['metode_bacaan_default'] as String?) ?? 'IQRO',
        nominalInfaqDefault: (profile['nominal_infaq_default'] as int?) ?? 0,
      );
      if (!reg.ok) {
        debugPrint('CloudSync: cannot claim $kodeTpq: ${reg.message}');
        return;
      }
      mine = await _membershipsFor(kodeTpq);
      if (mine.isEmpty) return;
    }

    final roles = mine.map((m) => m.role).toSet();
    final tpqId = mine.first.tpqId;
    if (roles.contains('kepala')) {
      await _pushAsKepala(repo, supa, tpqId, profile);
    } else if (roles.contains('ustadz') || roles.contains('mentor')) {
      await _pushSetoran(repo, supa, tpqId);
    }
    // wali: read-only, nothing to push.
  }

  static Future<void> _pushAsKepala(
    TpqRepository repo,
    SupabaseClient supa,
    String tpqId,
    Map<String, Object?> profile,
  ) async {
    // Upload QRIS & TTD images to Supabase Storage if present locally
    String? qrisUrl;
    final qrisPath = profile['qris_image_path'] as String?;
    if (qrisPath != null && qrisPath.isNotEmpty && File(qrisPath).existsSync()) {
      qrisUrl = await uploadAssetImage(
        tpqId: tpqId,
        fileName: 'qris_statis.png',
        file: File(qrisPath),
      );
    }
    String? ttdUrl;
    final ttdPath = profile['ttd_image_path'] as String?;
    if (ttdPath != null && ttdPath.isNotEmpty && File(ttdPath).existsSync()) {
      ttdUrl = await uploadAssetImage(
        tpqId: tpqId,
        fileName: 'ttd_kepala.png',
        file: File(ttdPath),
      );
    }

    await supa.from('tpq_institutions').update({
      'nama_tpq': (profile['nama_tpq'] as String?) ?? 'TPQ Digital',
      'nama_kepala_tpq': profile['nama_kepala_tpq'],
      'alamat': profile['alamat'],
      'metode_bacaan_default': (profile['metode_bacaan_default'] as String?) ?? 'IQRO',
      'nominal_infaq_default': (profile['nominal_infaq_default'] as int?) ?? 0,
      'qris_mode': (profile['qris_mode'] as String?) ?? 'STATIS',
      'qris_static_payload': profile['qris_static_payload'],
      'template_wa_setoran': profile['template_wa_setoran'],
      'template_wa_infaq': profile['template_wa_infaq'],
      if (qrisUrl != null) 'qris_image_url': qrisUrl,
      if (ttdUrl != null) 'ttd_image_url': ttdUrl,
    }).eq('id', tpqId);

    // Ustadz: cloud id == local uuid (legacy rows matched by name)
    final localUstadz = await repo.listUstadz(activeOnly: false);
    final remoteUstadzRows = await supa.from('ustadz').select('id, nama').eq('tpq_id', tpqId);
    final remoteUstadzIds = <String>{};
    final remoteUstadzIdByName = <String, String>{};
    for (final r in (remoteUstadzRows as List<dynamic>)) {
      remoteUstadzIds.add(r['id'] as String);
      remoteUstadzIdByName[(r['nama'] as String).toLowerCase()] = r['id'] as String;
    }
    for (final u in localUstadz) {
      final localUuid = u['uuid'] as String;
      final nama = (u['nama'] as String).trim();
      final payload = {
        'tpq_id': tpqId,
        'nama': nama,
        'no_wa': u['no_wa'],
        'spesialisasi': u['spesialisasi'],
        'is_active': ((u['is_active'] as int?) ?? 1) == 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      final remoteId = remoteUstadzIds.contains(localUuid)
          ? localUuid
          : remoteUstadzIdByName[nama.toLowerCase()];
      if (remoteId != null) {
        await supa.from('ustadz').update(payload).eq('id', remoteId);
      } else {
        await supa.from('ustadz').insert({'id': localUuid, ...payload});
      }
    }

    // Santri: cloud id == local uuid (legacy rows matched by kode_akses_rapor)
    final santriCloudIdByLocalId = await _pushSantri(repo, supa, tpqId);

    await _pushSetoran(repo, supa, tpqId, santriCloudIdByLocalId: santriCloudIdByLocalId);

    // Tagihan Infaq
    final localBills = await repo.listTagihan();
    for (final b in localBills) {
      final remoteSantriId = santriCloudIdByLocalId[b['santri_id'] as int];
      if (remoteSantriId == null) continue;
      await supa.from('tagihan_infaq').upsert({
        'tpq_id': tpqId,
        'santri_id': remoteSantriId,
        'periode_bulan': b['periode_bulan'],
        'nominal_pokok': b['nominal_pokok'],
        'nominal_qris_unik': b['nominal_qris_unik'],
        'grup_bayar_kode': b['grup_bayar_kode'],
        'status_pembayaran': b['status_pembayaran'],
        'metode_bayar': b['metode_bayar'],
        'tanggal_lunas': b['tanggal_lunas'],
        'catatan_pembayaran': b['catatan_pembayaran'],
      }, onConflict: 'santri_id,periode_bulan');
    }

    // Kas TPQ (append-only by content key)
    final localKas = await repo.listKas(limit: 500);
    final remoteKasRows = await supa
        .from('kas_tpq')
        .select('tanggal, jenis, kategori, nominal, keterangan')
        .eq('tpq_id', tpqId);
    final existingKasKeys = <String>{
      for (final r in (remoteKasRows as List<dynamic>)) _kasKey(r as Map<String, dynamic>),
    };
    for (final k in localKas) {
      final key = _kasKey(k);
      if (existingKasKeys.contains(key)) continue;
      await supa.from('kas_tpq').insert({
        'tpq_id': tpqId,
        'tanggal': k['tanggal'],
        'jenis': k['jenis'],
        'kategori': k['kategori'],
        'nominal': k['nominal'],
        'keterangan': k['keterangan'],
      });
      existingKasKeys.add(key);
    }
  }

  static String _kasKey(Map<String, dynamic> k) =>
      '${k['tanggal']}|${k['jenis']}|${k['kategori']}|${k['nominal']}|${k['keterangan'] ?? ''}';

  static Future<Map<int, String>> _pushSantri(
    TpqRepository repo,
    SupabaseClient supa,
    String tpqId,
  ) async {
    final localSantri = await repo.listSantri(activeOnly: false);
    final remoteRows =
        await supa.from('santri').select('id, kode_akses_rapor').eq('tpq_id', tpqId);
    final remoteIds = <String>{};
    final remoteIdByKode = <String, String>{};
    for (final r in (remoteRows as List<dynamic>)) {
      remoteIds.add(r['id'] as String);
      remoteIdByKode[r['kode_akses_rapor'] as String] = r['id'] as String;
    }
    final result = <int, String>{};
    for (final s in localSantri) {
      final localId = s['id'] as int;
      final localUuid = s['uuid'] as String;
      final kodeAkses = (s['kode_akses_rapor'] as String).trim();
      final payload = {
        'tpq_id': tpqId,
        'nama': s['nama'],
        'nama_wali': s['nama_wali'],
        'no_wa_wali': s['no_wa_wali'],
        'level_bacaan': s['level_bacaan'],
        'nilai_tajwid_terakhir': s['nilai_tajwid_terakhir'] ?? 'B+',
        'catatan_rapor': s['catatan_rapor'],
        'kode_akses_rapor': kodeAkses,
        'status_infaq': s['status_infaq'] ?? 'REGULER',
        'nominal_infaq_khusus': s['nominal_infaq_khusus'],
        'kode_unik_infaq': s['kode_unik_infaq'],
        'is_active': ((s['is_active'] as int?) ?? 1) == 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      final remoteId = remoteIds.contains(localUuid) ? localUuid : remoteIdByKode[kodeAkses];
      if (remoteId != null) {
        await supa.from('santri').update(payload).eq('id', remoteId);
        result[localId] = remoteId;
      } else {
        await supa.from('santri').insert({'id': localUuid, ...payload});
        result[localId] = localUuid;
      }
    }
    return result;
  }

  /// Pushes local setoran not yet in the cloud (cloud id == local sync_uuid).
  /// On ustadz/mentor devices the local santri/ustadz uuid already equals the cloud id.
  static Future<void> _pushSetoran(
    TpqRepository repo,
    SupabaseClient supa,
    String tpqId, {
    Map<int, String>? santriCloudIdByLocalId,
  }) async {
    final santriMap = santriCloudIdByLocalId ??
        {
          for (final s in await repo.listSantri(activeOnly: false))
            s['id'] as int: s['uuid'] as String,
        };
    final ustadzUuidByLocalId = {
      for (final u in await repo.listUstadz(activeOnly: false))
        u['id'] as int: u['uuid'] as String,
    };

    final remoteRows = await supa
        .from('setoran_hafalan')
        .select('id, santri_id, tanggal_waktu, ayat_atau_halaman')
        .eq('tpq_id', tpqId);
    final remoteIds = <String>{};
    final remoteKeys = <String>{};
    for (final r in (remoteRows as List<dynamic>)) {
      remoteIds.add(r['id'] as String);
      remoteKeys.add(_setoranKey(
          r['santri_id'] as String, r['ayat_atau_halaman'] as String, r['tanggal_waktu'] as String));
    }

    final localRows = await repo.db.query('setoran_hafalan', orderBy: 'tanggal_waktu ASC');
    for (final row in localRows) {
      final syncUuid = row['sync_uuid'] as String;
      if (remoteIds.contains(syncUuid)) continue;
      final remoteSantriId = santriMap[row['santri_id'] as int];
      if (remoteSantriId == null) continue;
      final ayat = row['ayat_atau_halaman'] as String;
      final tanggal = row['tanggal_waktu'] as String;
      final key = _setoranKey(remoteSantriId, ayat, _toUtcIso(tanggal));
      if (remoteKeys.contains(key)) continue;
      final localUstadzId = row['ustadz_id'] as int?;
      await supa.from('setoran_hafalan').insert({
        'id': syncUuid,
        'tpq_id': tpqId,
        'santri_id': remoteSantriId,
        'ustadz_id': localUstadzId == null ? null : ustadzUuidByLocalId[localUstadzId],
        'tanggal_waktu': _toUtcIso(tanggal),
        'metode_bacaan': row['metode_bacaan'],
        'nomor_surat': row['nomor_surat'],
        'surat_atau_jilid': row['surat_atau_jilid'],
        'ayat_mulai': row['ayat_mulai'],
        'ayat_selesai': row['ayat_selesai'],
        'ayat_atau_halaman': ayat,
        'is_lulus_tasmi': ((row['is_lulus_tasmi'] as int?) ?? 0) == 1,
        'nilai_kelancaran': row['nilai_kelancaran'],
        'nilai_tajwid': row['nilai_tajwid'],
        'catatan_ustadz': row['catatan_ustadz'],
        'status_verifikasi': row['status_verifikasi'] ?? 'VERIFIED',
        'pencatat_nama': row['pencatat_nama'] ?? 'Ustadz',
      });
      remoteIds.add(syncUuid);
      remoteKeys.add(key);
    }
  }

  static String _setoranKey(String santriId, String ayat, String tanggal) =>
      '$santriId|$ayat|${tanggal.length >= 10 ? tanggal.substring(0, 10) : tanggal}';

  /// Local timestamps are naive local ISO strings; store them as UTC in the cloud.
  static String _toUtcIso(String local) {
    final dt = DateTime.tryParse(local);
    return dt == null ? local : dt.toUtc().toIso8601String();
  }

  static String _toLocalIso(String cloud) {
    final dt = DateTime.tryParse(cloud);
    return dt == null ? cloud : dt.toLocal().toIso8601String();
  }

  static Future<int> _pullCloudToLocal(TpqRepository repo) async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null) return 0;
    final db = repo.db;

    final profile = await repo.getProfile();
    final localKode = (profile?['kode_tpq'] as String?)?.toUpperCase();
    final all = await fetchMembershipsForCurrentUser();
    final mine = localKode == null
        ? all.where((m) => m.tpqId == all.firstOrNull?.tpqId).toList()
        : all.where((m) => m.kodeTpq.toUpperCase() == localKode).toList();
    if (mine.isEmpty) return 0;
    final tpqId = mine.first.tpqId;
    final isKepala = mine.any((m) => m.role == 'kepala');
    final isWali = mine.any((m) => m.role == 'wali');

    final inst = await supa.from('tpq_institutions').select().eq('id', tpqId).single();

    // Profile: mirror devices take the cloud profile; a kepala device keeps its own.
    if (profile == null || !isKepala) {
      final values = {
        'kode_tpq': inst['kode_tpq'],
        'nama_tpq': inst['nama_tpq'],
        'nama_kepala_tpq': inst['nama_kepala_tpq'],
        'alamat': inst['alamat'],
        'metode_bacaan_default': inst['metode_bacaan_default'] ?? 'IQRO',
        'nominal_infaq_default': inst['nominal_infaq_default'] ?? 0,
        'qris_mode': inst['qris_mode'] ?? 'STATIS',
        'qris_static_payload': inst['qris_static_payload'],
        'template_wa_setoran': inst['template_wa_setoran'],
        'template_wa_infaq': inst['template_wa_infaq'],
      };
      if (profile == null) {
        await db.insert('tpq_profile', {'id': 1, ...values});
      } else {
        await db.update('tpq_profile', values, where: 'id = 1');
      }
    }

    // Ustadz (RLS returns none for wali)
    final ustadzLocalIdByCloudId = <String, int>{};
    final localUstadz = await db.query('ustadz');
    final remoteUstadz = await supa.from('ustadz').select().eq('tpq_id', tpqId);
    for (final r in (remoteUstadz as List<dynamic>)) {
      final cloudId = r['id'] as String;
      final match = localUstadz.where((u) => u['uuid'] == cloudId).firstOrNull ??
          localUstadz
              .where((u) =>
                  (u['nama'] as String).toLowerCase() == (r['nama'] as String).toLowerCase())
              .firstOrNull;
      final values = {
        'nama': r['nama'],
        'no_wa': r['no_wa'],
        'spesialisasi': r['spesialisasi'],
        'is_active': (r['is_active'] as bool? ?? true) ? 1 : 0,
      };
      if (match != null) {
        if (!isKepala) {
          await db.update('ustadz', {'uuid': cloudId, ...values},
              where: 'id = ?', whereArgs: [match['id']]);
        }
        ustadzLocalIdByCloudId[cloudId] = match['id'] as int;
      } else {
        ustadzLocalIdByCloudId[cloudId] =
            await db.insert('ustadz', {'uuid': cloudId, ...values});
      }
    }

    // Santri (RLS limits wali to their own children)
    final santriLocalIdByCloudId = <String, int>{};
    final localSantri = await db.query('santri');
    final remoteSantri = await supa.from('santri').select().eq('tpq_id', tpqId);
    for (final r in (remoteSantri as List<dynamic>)) {
      final cloudId = r['id'] as String;
      final kodeAkses = r['kode_akses_rapor'] as String;
      final match = localSantri.where((s) => s['uuid'] == cloudId).firstOrNull ??
          localSantri.where((s) => s['kode_akses_rapor'] == kodeAkses).firstOrNull;
      final values = <String, Object?>{
        'nama': r['nama'],
        'nama_wali': r['nama_wali'],
        'no_wa_wali': r['no_wa_wali'],
        'level_bacaan': r['level_bacaan'],
        'nilai_tajwid_terakhir': r['nilai_tajwid_terakhir'] ?? 'B+',
        'catatan_rapor': r['catatan_rapor'],
        'kode_akses_rapor': kodeAkses,
        'status_infaq': r['status_infaq'] ?? 'REGULER',
        'nominal_infaq_khusus': r['nominal_infaq_khusus'],
        'kode_unik_infaq': r['kode_unik_infaq'],
        'is_active': (r['is_active'] as bool? ?? true) ? 1 : 0,
      };
      if (match != null) {
        if (!isKepala) {
          try {
            await db.update('santri', {'uuid': cloudId, ...values},
                where: 'id = ?', whereArgs: [match['id']]);
          } on DatabaseException {
            values.remove('kode_unik_infaq');
            await db.update('santri', {'uuid': cloudId, ...values},
                where: 'id = ?', whereArgs: [match['id']]);
          }
        }
        santriLocalIdByCloudId[cloudId] = match['id'] as int;
      } else {
        try {
          santriLocalIdByCloudId[cloudId] =
              await db.insert('santri', {'uuid': cloudId, ...values});
        } on DatabaseException {
          values['kode_unik_infaq'] = null;
          santriLocalIdByCloudId[cloudId] =
              await db.insert('santri', {'uuid': cloudId, ...values});
        }
      }
    }

    // Setoran made on any device
    final localSetoran =
        await db.query('setoran_hafalan', columns: ['sync_uuid', 'santri_id', 'ayat_atau_halaman', 'tanggal_waktu']);
    final localSyncIds = localSetoran.map((s) => s['sync_uuid'] as String).toSet();
    final localKeys = localSetoran
        .map((s) => _setoranKey('${s['santri_id']}', s['ayat_atau_halaman'] as String,
            s['tanggal_waktu'] as String))
        .toSet();
    final remoteSetoran = await supa
        .from('setoran_hafalan')
        .select()
        .eq('tpq_id', tpqId)
        .order('tanggal_waktu');
    final touchedSantri = <int>{};
    var pulled = 0;
    for (final r in (remoteSetoran as List<dynamic>)) {
      final cloudId = r['id'] as String;
      if (localSyncIds.contains(cloudId)) continue;
      final localSantriId = santriLocalIdByCloudId[r['santri_id'] as String];
      if (localSantriId == null) continue;
      final tanggal = _toLocalIso(r['tanggal_waktu'] as String);
      final key = _setoranKey('$localSantriId', r['ayat_atau_halaman'] as String, tanggal);
      if (localKeys.contains(key)) continue;
      final cloudUstadz = r['ustadz_id'] as String?;
      await db.insert('setoran_hafalan', {
        'sync_uuid': cloudId,
        'santri_id': localSantriId,
        'ustadz_id': cloudUstadz == null ? null : ustadzLocalIdByCloudId[cloudUstadz],
        'tanggal_waktu': tanggal,
        'metode_bacaan': r['metode_bacaan'],
        'nomor_surat': r['nomor_surat'],
        'surat_atau_jilid': r['surat_atau_jilid'],
        'ayat_mulai': r['ayat_mulai'],
        'ayat_selesai': r['ayat_selesai'],
        'ayat_atau_halaman': r['ayat_atau_halaman'],
        'is_lulus_tasmi': (r['is_lulus_tasmi'] as bool? ?? false) ? 1 : 0,
        'nilai_kelancaran': r['nilai_kelancaran'],
        'nilai_tajwid': r['nilai_tajwid'],
        'catatan_ustadz': r['catatan_ustadz'],
        'audio_path': null,
        'status_verifikasi': r['status_verifikasi'] ?? 'VERIFIED',
        'pencatat_nama': r['pencatat_nama'] ?? 'Ustadz',
        'wa_terkirim': 1,
      });
      localSyncIds.add(cloudId);
      localKeys.add(key);
      touchedSantri.add(localSantriId);
      pulled++;
    }
    if (touchedSantri.isNotEmpty) {
      await db.transaction((txn) async {
        for (final id in touchedSantri) {
          await repo.recomputeSantriState(txn, id);
        }
      });
    }

    // Bills: wali sees their child's bills; a kepala on a fresh device restores them.
    if (isWali || (isKepala && profile == null)) {
      final remoteBills = await supa.from('tagihan_infaq').select().eq('tpq_id', tpqId);
      for (final b in (remoteBills as List<dynamic>)) {
        final localSantriId = santriLocalIdByCloudId[b['santri_id'] as String];
        if (localSantriId == null) continue;
        final tglLunas = b['tanggal_lunas'] as String?;
        await db.insert(
          'tagihan_infaq',
          {
            'santri_id': localSantriId,
            'periode_bulan': b['periode_bulan'],
            'nominal_pokok': b['nominal_pokok'],
            'nominal_qris_unik': b['nominal_qris_unik'],
            'grup_bayar_kode': b['grup_bayar_kode'],
            'status_pembayaran': b['status_pembayaran'],
            'metode_bayar': b['metode_bayar'],
            'tanggal_lunas': tglLunas == null ? null : _toLocalIso(tglLunas),
            'catatan_pembayaran': b['catatan_pembayaran'],
          },
          conflictAlgorithm: isKepala ? ConflictAlgorithm.ignore : ConflictAlgorithm.replace,
        );
      }
    }

    // Kas: only when a kepala restores onto a fresh device.
    if (isKepala && profile == null) {
      final remoteKas = await supa.from('kas_tpq').select().eq('tpq_id', tpqId);
      for (final k in (remoteKas as List<dynamic>)) {
        await db.insert('kas_tpq', {
          'tanggal': k['tanggal'],
          'jenis': k['jenis'],
          'kategori': k['kategori'],
          'nominal': k['nominal'],
          'keterangan': k['keterangan'],
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    }
    // Also repairs phones that were filled by an older version.
    if (isKepala) await repo.sambungkanKasInfaq(hapusSisa: profile == null);

    return pulled;
  }
}
