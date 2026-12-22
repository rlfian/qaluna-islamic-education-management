import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/cloud_sync_service.dart';
import 'form_helpers.dart';
import 'jilid_widgets.dart';
import 'kit.dart';

const _siteUrl = 'https://rlfian.github.io/qaluna-islamic-education-management';
const _supportEmail = 'rlfiann26@gmail.com';

Future<void> _open(BuildContext context, Uri uri, String fallback) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) await showActionMessage(context, fallback, title: 'Tidak bisa dibuka');
}

/// Privacy policy, account deletion and sign-out, reachable from every home page.
Future<void> showAccountPrivacySheet(BuildContext context, {VoidCallback? onLogout}) {
  final email = CloudSyncService.isLoggedIn ? CloudSyncService.client?.auth.currentUser?.email : null;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Tx('Akun dan privasi', size: 20, weight: w7),
            Tx.sub(email ?? 'Belum masuk akun di HP ini.'),
            const SizedBox(height: 8),
            RuledRow(
              title: 'Kebijakan privasi',
              subtitle: 'Data yang dipakai aplikasi dan cara kami menjaganya',
              onTap: () => _open(
                ctx,
                Uri.parse('$_siteUrl/PRIVACY_POLICY'),
                'Buka $_siteUrl/PRIVACY_POLICY di browser Anda.',
              ),
            ),
            RuledRow(
              title: 'Hapus akun dan data',
              subtitle: 'Ajukan penghapusan akun masuk dan data di server',
              onTap: () => _showDeleteAccountDialog(ctx, email),
            ),
            if (onLogout != null)
              RuledRow(
                title: 'Keluar',
                subtitle: 'Data di HP ini tetap tersimpan',
                onTap: () {
                  Navigator.pop(ctx);
                  onLogout();
                },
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
      title: const Text('Hapus akun dan data'),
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
          child: const Text('Baca detail'),
        ),
        TextButton(
          onPressed: () => _open(
            ctx,
            Uri.parse('mailto:$_supportEmail?subject=${Uri.encodeComponent('Hapus Akun QALUNA')}'
                '&body=${Uri.encodeComponent('Saya meminta penghapusan akun dan data QALUNA.\n'
                    'Email akun: ${email ?? ''}\nKode Lembaga (jika Kepala TPQ): ')}'),
            'Kirim email ke $_supportEmail dengan subjek "Hapus Akun QALUNA".',
          ),
          child: const Text('Kirim permintaan'),
        ),
      ],
    ),
  );
}
