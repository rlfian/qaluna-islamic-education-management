import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
}
