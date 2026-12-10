import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'tpq_repository.dart';

class CloudMembership {
  final String tpqId;
  final String kodeTpq;
  final String namaTpq;
  final String role;
  final String displayName;

  const CloudMembership({
    required this.tpqId,
    required this.kodeTpq,
    required this.namaTpq,
    required this.role,
    required this.displayName,
  });
}

/// Optional Supabase + Google Sign-In Multi-Tenant Cloud Service.
/// Activates automatically when SUPABASE_URL & SUPABASE_ANON_KEY are provided via --dart-define.
class CloudSyncService {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isLoggedIn =>
      isConfigured && (client?.auth.currentUser != null);

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured) return;
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }

  static SupabaseClient? get client =>
      isConfigured ? Supabase.instance.client : null;

  /// Signs in with Google OAuth (Android native picker -> Supabase ID token).
  static Future<User?> signInWithGoogle() async {
    final supa = client;
    if (supa == null) {
      throw StateError(
        'Konfigurasi Cloud Supabase belum diisi pada build ini. Gunakan mode perangkat lokal atau isi SUPABASE_URL & SUPABASE_ANON_KEY.',
      );
    }
    final googleSignIn = GoogleSignIn(
      serverClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
    );
    final googleUser = await googleSignIn.signIn();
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

  static Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    final supa = client;
    if (supa != null) {
      await supa.auth.signOut();
    }
  }

  /// Auto-detects all TPQs & roles belonging to the signed-in email via `tpq_memberships`.
  static Future<List<CloudMembership>> fetchMembershipsForCurrentUser() async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null || user.email == null) return const [];

    final rows = await supa
        .from('tpq_memberships')
        .select('tpq_id, role, display_name, tpq_institutions(kode_tpq, nama_tpq)')
        .ilike('email', user.email!);

    return (rows as List<dynamic>).map((raw) {
      final m = raw as Map<String, dynamic>;
      final inst = m['tpq_institutions'] as Map<String, dynamic>? ?? const {};
      return CloudMembership(
        tpqId: m['tpq_id'] as String,
        kodeTpq: (inst['kode_tpq'] as String?) ?? '',
        namaTpq: (inst['nama_tpq'] as String?) ?? 'TPQ Digital',
        role: m['role'] as String,
        displayName: (m['display_name'] as String?) ?? user.email!,
      );
    }).toList();
  }

  /// Joins an existing TPQ by its unique `kode_tpq` (e.g. QAL-8392).
  static Future<CloudMembership?> joinTpqByCode({
    required String kodeTpq,
    required String role,
    required String displayName,
    String? noWa,
  }) async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null || user.email == null) return null;

    final inst = await supa
        .from('tpq_institutions')
        .select('id, kode_tpq, nama_tpq')
        .eq('kode_tpq', kodeTpq.trim().toUpperCase())
        .maybeSingle();
    if (inst == null) return null;

    await supa.from('tpq_memberships').upsert({
      'tpq_id': inst['id'],
      'user_id': user.id,
      'email': user.email,
      'role': role,
      'display_name': displayName.trim(),
      'no_wa': noWa,
    });

    return CloudMembership(
      tpqId: inst['id'] as String,
      kodeTpq: inst['kode_tpq'] as String,
      namaTpq: inst['nama_tpq'] as String,
      role: role,
      displayName: displayName.trim(),
    );
  }

  /// Registers a new TPQ institution in Supabase and links the current user as `kepala`.
  static Future<CloudMembership?> registerNewTpqInCloud({
    required String kodeTpq,
    required String namaTpq,
    String? namaKepala,
    String? alamat,
    String metodeDefault = 'IQRO',
    int nominalInfaqDefault = 0,
  }) async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null || user.email == null) return null;

    final inst = await supa
        .from('tpq_institutions')
        .insert({
          'kode_tpq': kodeTpq.trim().toUpperCase(),
          'nama_tpq': namaTpq.trim(),
          'nama_kepala_tpq': namaKepala?.trim(),
          'alamat': alamat?.trim(),
          'metode_bacaan_default': metodeDefault,
          'nominal_infaq_default': nominalInfaqDefault,
          'created_by': user.id,
        })
        .select('id, kode_tpq, nama_tpq')
        .single();

    await supa.from('tpq_memberships').upsert({
      'tpq_id': inst['id'],
      'user_id': user.id,
      'email': user.email,
      'role': 'kepala',
      'display_name': (namaKepala?.trim().isNotEmpty == true)
          ? namaKepala!.trim()
          : user.email!,
    });

    return CloudMembership(
      tpqId: inst['id'] as String,
      kodeTpq: inst['kode_tpq'] as String,
      namaTpq: inst['nama_tpq'] as String,
      role: 'kepala',
      displayName: namaKepala?.trim() ?? user.email!,
    );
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
    await supa.storage.from('qaluna-assets').upload(
          storagePath,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return supa.storage.from('qaluna-assets').getPublicUrl(storagePath);
  }

  /// Email/Password Auth against Supabase (works immediately while Google OAuth is being configured).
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

  static bool _syncRunning = false;

  static void syncLocalToCloudInBackground(TpqRepository repo) {
    if (!isLoggedIn || _syncRunning) return;
    unawaited(syncLocalToCloud(repo).catchError((Object e) {
      debugPrint('CloudSync background error: $e');
    }));
  }

  /// Pushes local SQLite TPQ state to Supabase multi-tenant tables (`tpq_institutions`, `ustadz`, `santri`, `setoran_hafalan`, `tagihan_infaq`, `kas_tpq`).
  static Future<void> syncLocalToCloud(TpqRepository repo) async {
    final supa = client;
    final user = supa?.auth.currentUser;
    if (supa == null || user == null || _syncRunning) return;
    _syncRunning = true;
    try {
      final profile = await repo.getProfile();
      if (profile == null) return;
      final kodeTpq = ((profile['kode_tpq'] as String?) ?? '').trim().toUpperCase();
      if (kodeTpq.isEmpty) return;

      var inst = await supa
          .from('tpq_institutions')
          .select('id')
          .eq('kode_tpq', kodeTpq)
          .maybeSingle();

      String tpqId;
      if (inst == null) {
        final inserted = await supa
            .from('tpq_institutions')
            .insert({
              'kode_tpq': kodeTpq,
              'nama_tpq': (profile['nama_tpq'] as String?) ?? 'TPQ Digital',
              'nama_kepala_tpq': profile['nama_kepala_tpq'],
              'alamat': profile['alamat'],
              'metode_bacaan_default': (profile['metode_bacaan_default'] as String?) ?? 'IQRO',
              'nominal_infaq_default': (profile['nominal_infaq_default'] as int?) ?? 0,
              'qris_mode': (profile['qris_mode'] as String?) ?? 'STATIS',
              'qris_static_payload': profile['qris_static_payload'],
              'created_by': user.id,
            })
            .select('id')
            .single();
        tpqId = inserted['id'] as String;
        await supa.from('tpq_memberships').upsert({
          'tpq_id': tpqId,
          'user_id': user.id,
          'email': user.email ?? '',
          'role': 'kepala',
          'display_name': (profile['nama_kepala_tpq'] as String?) ?? (user.email ?? 'Kepala TPQ'),
        });
      } else {
        tpqId = inst['id'] as String;
      }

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
        if (qrisUrl != null) 'qris_image_url': qrisUrl,
        if (ttdUrl != null) 'ttd_image_url': ttdUrl,
      }).eq('id', tpqId);

      // Sync Ustadz
      final localUstadz = await repo.listUstadz(activeOnly: false);
      final remoteUstadzRows = await supa.from('ustadz').select('id, nama').eq('tpq_id', tpqId);
      final ustadzIdByName = <String, String>{
        for (final r in (remoteUstadzRows as List<dynamic>))
          (r['nama'] as String).toLowerCase(): r['id'] as String,
      };
      for (final u in localUstadz) {
        final nama = (u['nama'] as String).trim();
        if (ustadzIdByName.containsKey(nama.toLowerCase())) continue;
        final ins = await supa
            .from('ustadz')
            .insert({
              'tpq_id': tpqId,
              'nama': nama,
              'no_wa': u['no_wa'],
              'spesialisasi': u['spesialisasi'],
              'is_active': ((u['is_active'] as int?) ?? 1) == 1,
            })
            .select('id')
            .single();
        ustadzIdByName[nama.toLowerCase()] = ins['id'] as String;
      }

      // Sync Santri
      final localSantri = await repo.listSantri(activeOnly: false);
      final remoteSantriRows =
          await supa.from('santri').select('id, kode_akses_rapor').eq('tpq_id', tpqId);
      final santriUuidByLocalId = <int, String>{};
      final santriUuidByKode = <String, String>{
        for (final r in (remoteSantriRows as List<dynamic>))
          (r['kode_akses_rapor'] as String): r['id'] as String,
      };
      for (final s in localSantri) {
        final localId = s['id'] as int;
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
        };
        if (santriUuidByKode.containsKey(kodeAkses)) {
          final uid = santriUuidByKode[kodeAkses]!;
          await supa.from('santri').update(payload).eq('id', uid);
          santriUuidByLocalId[localId] = uid;
        } else {
          final ins = await supa.from('santri').insert(payload).select('id').single();
          final uid = ins['id'] as String;
          santriUuidByKode[kodeAkses] = uid;
          santriUuidByLocalId[localId] = uid;
        }
      }

      // Sync Setoran Hafalan (append-only check by santri_id + tanggal_waktu + ayat_atau_halaman)
      final remoteSetoranRows = await supa
          .from('setoran_hafalan')
          .select('santri_id, tanggal_waktu, ayat_atau_halaman')
          .eq('tpq_id', tpqId);
      final existingSetoranKeys = <String>{
        for (final r in (remoteSetoranRows as List<dynamic>))
          '${r['santri_id']}|${r['ayat_atau_halaman']}|${(r['tanggal_waktu'] as String).substring(0, 10)}',
      };
      for (final s in localSantri) {
        final localId = s['id'] as int;
        final remoteSantriId = santriUuidByLocalId[localId];
        if (remoteSantriId == null) continue;
        final logs = await repo.listSetoran(santriId: localId, limit: 100);
        for (final row in logs) {
          final tgl = (row['tanggal_waktu'] as String).substring(0, 10);
          final ayat = row['ayat_atau_halaman'] as String;
          final key = '$remoteSantriId|$ayat|$tgl';
          if (existingSetoranKeys.contains(key)) continue;
          final suratNama = row['surat_atau_jilid'] as String;
          await supa.from('setoran_hafalan').insert({
            'tpq_id': tpqId,
            'santri_id': remoteSantriId,
            'tanggal_waktu': row['tanggal_waktu'],
            'metode_bacaan': row['metode_bacaan'],
            'nomor_surat': row['nomor_surat'],
            'surat_atau_jilid': suratNama,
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
          existingSetoranKeys.add(key);
        }
      }

      // Sync Tagihan Infaq
      final localBills = await repo.listTagihan();
      for (final b in localBills) {
        final localSantriId = b['santri_id'] as int;
        final remoteSantriId = santriUuidByLocalId[localSantriId];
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

      // Sync Kas TPQ
      final localKas = await repo.listKas(limit: 200);
      final remoteKasRows = await supa
          .from('kas_tpq')
          .select('tanggal, jenis, kategori, nominal, keterangan')
          .eq('tpq_id', tpqId);
      final existingKasKeys = <String>{
        for (final r in (remoteKasRows as List<dynamic>))
          '${r['tanggal']}|${r['jenis']}|${r['kategori']}|${r['nominal']}|${r['keterangan'] ?? ''}',
      };
      for (final k in localKas) {
        final key =
            '${k['tanggal']}|${k['jenis']}|${k['kategori']}|${k['nominal']}|${k['keterangan'] ?? ''}';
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
    } finally {
      _syncRunning = false;
    }
  }
}
