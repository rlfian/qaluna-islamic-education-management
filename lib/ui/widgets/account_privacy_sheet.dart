import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/cloud_sync_service.dart';
import '../../theme/tpq_tokens.dart';
import 'form_helpers.dart';

const _siteUrl = 'https://rlfian.github.io/qaluna-islamic-education-management';
const _supportEmail = 'rlfiann26@gmail.com';

Future<void> _open(BuildContext context, Uri uri, String fallback) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) await showActionMessage(context, fallback, title: 'Tidak Dapat Dibuka');
}

/// Privacy policy and account deletion, reachable from every screen header.
Future<void> showAccountPrivacySheet(BuildContext context) {
  final email = CloudSyncService.isLoggedIn ? CloudSyncService.client?.auth.currentUser?.email : null;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Akun & Privasi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              email == null ? 'Belum masuk akun cloud di HP ini.' : 'Akun cloud: $email',
              style: const TextStyle(fontSize: 12.5, color: TPQTokens.textMuted),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined, color: TPQTokens.brandInfoBlue),
              title: const Text('Kebijakan Privasi'),
              subtitle: const Text('Data yang dipakai aplikasi dan cara kami menjaganya'),
              onTap: () => _open(
                ctx,
                Uri.parse('$_siteUrl/PRIVACY_POLICY'),
                'Buka $_siteUrl/PRIVACY_POLICY di browser Anda.',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_forever_outlined, color: TPQTokens.brandCoralText),
              title: const Text('Hapus Akun & Data Cloud'),
              subtitle: const Text('Ajukan penghapusan akun login dan data Anda'),
              onTap: () => _showDeleteAccountDialog(ctx, email),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showDeleteAccountDialog(BuildContext context, String? email) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Akun & Data Cloud'),
      content: SingleChildScrollView(
        child: Text(
          'Kirim permintaan dari email yang terdaftar di akun QALUNA Anda. Akun login dan data cloud Anda '
          'dihapus paling lambat 30 hari setelah kami konfirmasi.\n\n'
          '${Theme.of(ctx).platform == TargetPlatform.iOS ? 'Data yang tersimpan di HP ini terhapus saat aplikasi QALUNA dihapus dari iPhone.' : 'Data yang tersimpan di HP ini dapat dihapus lewat Setelan Android > Aplikasi > QALUNA > Penyimpanan > Hapus data.'}',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        TextButton(
          onPressed: () => _open(
            ctx,
            Uri.parse('$_siteUrl/DELETE_ACCOUNT'),
            'Buka $_siteUrl/DELETE_ACCOUNT di browser Anda.',
          ),
          child: const Text('Baca Detail'),
        ),
        ElevatedButton(
          onPressed: () => _open(
            ctx,
            Uri.parse('mailto:$_supportEmail?subject=${Uri.encodeComponent('Hapus Akun QALUNA')}'
                '&body=${Uri.encodeComponent('Saya meminta penghapusan akun dan data QALUNA.\n'
                    'Email akun: ${email ?? ''}\nKode Lembaga (jika Kepala TPQ): ')}'),
            'Kirim email ke $_supportEmail dengan subjek "Hapus Akun QALUNA".',
          ),
          child: const Text('Kirim Permintaan'),
        ),
      ],
    ),
  );
}
