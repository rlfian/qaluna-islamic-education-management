import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/surah_lookup.dart';
import '../../services/murajaah_service.dart';
import '../../services/qris_service.dart';
import '../../services/report_pdf_service.dart';
import '../../services/tpq_repository.dart';
import '../../services/wa_service.dart';
import '../../theme/tpq_tokens.dart';
import '../widgets/qaluna_icons.dart';
import '../widgets/qaluna_widgets.dart';

class WaliShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final int? verifiedSantriId;

  const WaliShell({
    super.key,
    required this.repo,
    required this.onSwitchRole,
    this.verifiedSantriId,
  });

  @override
  State<WaliShell> createState() => _WaliShellState();
}

class _WaliShellState extends State<WaliShell> {
  int _tab = 0;
  bool _loading = true;
  bool _gateVerified = false;
  bool _showAll114Surah = false;
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  Map<String, Object?>? _selectedSantri;
  List<Map<String, Object?>> _setoranList = [];
  List<Map<String, Object?>> _progresList = [];
  List<Map<String, Object?>> _tagihanSantri = [];

  final _gateCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _gateVerified = widget.verifiedSantriId != null;
    _refresh();
  }

  @override
  void dispose() {
    _gateCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final allSantri = await widget.repo.listSantri(activeOnly: true);
      List<Map<String, Object?>> santri = allSantri;
      if (widget.verifiedSantriId != null) {
        final primary = allSantri.where((s) => s['id'] == widget.verifiedSantriId).firstOrNull;
        if (primary != null) {
          final wa = primary['no_wa_wali'] as String?;
          santri = (wa != null && wa.isNotEmpty)
              ? allSantri.where((s) => s['no_wa_wali'] == wa).toList()
              : [primary];
        }
      }
      Map<String, Object?>? chosen = _selectedSantri;
      if (chosen != null) {
        chosen = santri.where((s) => s['id'] == chosen!['id']).firstOrNull ?? santri.firstOrNull;
      } else {
        chosen = santri.where((s) => s['id'] == widget.verifiedSantriId).firstOrNull ?? santri.firstOrNull;
      }

      List<Map<String, Object?>> setoran = [];
      List<Map<String, Object?>> progres = [];
      List<Map<String, Object?>> tagihan = [];
      if (chosen != null) {
        final sid = chosen['id'] as int;
        setoran = await widget.repo.listSetoran(santriId: sid, statusVerifikasi: 'VERIFIED');
        progres = await widget.repo.listProgresSurat(sid);
        final allTagihan = await widget.repo.listTagihan();
        tagihan = allTagihan.where((t) => t['santri_id'] == sid).toList();
      }

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _santriList = santri;
        _selectedSantri = chosen;
        _setoranList = setoran;
        _progresList = progres;
        _tagihanSantri = tagihan;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    return Scaffold(
      body: Column(
        children: [
          QalunaHeader(
            title: 'Portal Wali • ${_selectedSantri?['nama'] ?? 'Ananda'}',
            subtitle: 'Kode Lembaga: ${(_profile?['kode_tpq'] as String?) ?? 'LOKAL'} • QALUNA',
            institutionBadge: namaTpq,
            roleLabel: 'Keluar',
            onSwitchRole: widget.onSwitchRole,
            actions: [
              if (_santriList.length > 1)
                SizedBox(
                  width: 120,
                  child: DropdownButton<int>(
                  isExpanded: true,
                  dropdownColor: TPQTokens.brandEmeraldDeep,
                  value: _selectedSantri?['id'] as int?,
                  underline: const SizedBox.shrink(),
                  iconEnabledColor: Colors.white,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  items: _santriList
                      .map((s) => DropdownMenuItem(value: s['id'] as int, child: Text(s['nama'] as String, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (id) async {
                    final match = _santriList.firstWhere((s) => s['id'] == id);
                    setState(() => _selectedSantri = match);
                    await _refresh();
                  },
                ),
                ),
            ],
          ),
          QalunaOverlapBody(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _selectedSantri == null
                    ? const SingleChildScrollView(
                        padding: EdgeInsets.all(16),
                        child: EmptyStateCard(
                          icon: Icons.family_restroom,
                          title: 'Belum Ada Data Santri',
                          message: 'Tambahkan santri dari menu Kepala TPQ untuk melihat rapor.',
                        ),
                      )
                    : !_gateVerified
                        ? _buildD9Gate()
                        : switch (_tab) {
                            0 => _buildW1PesanWa(),
                            1 => _buildW2RaporAnak(),
                            2 => _buildW3PetaDanPiagam(),
                            _ => _buildW4BayarInfaq(),
                          },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_outlined), label: 'Pesan WA'),
          NavigationDestination(icon: Icon(Icons.assessment_outlined), label: 'Rapor'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Peta Juz 30'),
          NavigationDestination(icon: Icon(Icons.qr_code_2), label: 'Bayar Infaq'),
        ],
      ),
    );
  }

  /// D9 Pintu Rapor Wali (4 Angka Terakhir HP / PIN Rapor)
  Widget _buildD9Gate() {
    final s = _selectedSantri!;
    final wa = (s['no_wa_wali'] as String?) ?? '';
    final pin = (s['pin_rapor'] as String?) ?? '';
    final hasPinOrPhone = pin.isNotEmpty || wa.length >= 4;
    final expectedLast4 = pin.isNotEmpty
        ? pin
        : (wa.length >= 4 ? wa.substring(wa.length - 4) : '');

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pintu Verifikasi Wali Santri',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                hasPinOrPhone
                    ? 'Masukkan 4 angka terakhir nomor WA wali atau PIN Rapor untuk ${s['nama']}.'
                    : 'PIN/HP belum diset. Ketuk Masuk langsung untuk membuka rapor ${s['nama']}.',
                style: const TextStyle(color: TPQTokens.textMuted, fontSize: 13),
              ),
              if (hasPinOrPhone) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _gateCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '4 Angka Terakhir WA / PIN'),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (!hasPinOrPhone || _gateCtrl.text.trim() == expectedLast4) {
                          setState(() => _gateVerified = true);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('4 angka verifikasi tidak cocok')),
                          );
                        }
                      },
                      child: const Text('Buka Rapor Anak'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildW1PesanWa() {
    final s = _selectedSantri!;
    final latest = _setoranList.firstOrNull;
    final lulusJuz30 = _progresList
        .where((p) => (p['nomor_surat'] as int) >= 78 && p['status_hafalan'] == 'LULUS_TASMI')
        .length;
    final preview = latest == null
        ? 'Belum ada setoran terbaru untuk ${s['nama']}.'
        : WaService.buildSetoranMessage(
            namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
            namaSantri: s['nama'] as String,
            materi: '${latest['surat_atau_jilid']} (${latest['ayat_atau_halaman']})',
            nilai: '${latest['nilai_kelancaran']} (Tajwid ${latest['nilai_tajwid']})',
            catatan: (latest['catatan_ustadz'] as String?) ?? '-',
            customTemplate: _profile?['template_wa_setoran'] as String?,
          );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: BoxDecoration(
            color: TPQTokens.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: TPQTokens.borderCard),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                color: TPQTokens.brandEmeraldDeep,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'KARTU MENGAJI ANAK',
                      style: TextStyle(
                        color: TPQTokens.brandGoldFab,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${s['nama']} • ${latest != null ? (latest['tanggal_waktu'] as String).split('T').first : 'Hari Ini'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (latest != null) ...[
                      Text(
                        '${latest['surat_atau_jilid']} (${latest['ayat_atau_halaman']})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      StatusBadge(
                        text: '${latest['nilai_kelancaran']} • TAJWID ${latest['nilai_tajwid']}',
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      'Juz 30: $lulusJuz30 dari 37 Surat Lulus Tasmi\'',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: (lulusJuz30 / 37).clamp(0.0, 1.0),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                      backgroundColor: TPQTokens.surfaceSoftGray,
                      color: TPQTokens.brandGreenCta,
                    ),
                    const SizedBox(height: 12),
                    Text(preview, style: const TextStyle(fontSize: 13, color: TPQTokens.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: preview));
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Pesan laporan disalin ke clipboard')),
            );
          },
          icon: const Icon(Icons.copy),
          label: const Text('Salin Teks Laporan WA'),
        ),
      ],
    );
  }

  Widget _buildW2RaporAnak() {
    final s = _selectedSantri!;
    final lulusCount = _progresList.where((p) => p['status_hafalan'] == 'LULUS_TASMI').length;
    final raporWebUrl = ReportPdfService.buildRaporWebUrl(
      appsScriptBaseUrl: _profile?['rapor_apps_script_url'] as String?,
      kodeAksesRapor: s['kode_akses_rapor'] as String,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['nama'] as String, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text('Level: ${s['level_bacaan']} • Tajwid: ${s['nilai_tajwid_terakhir']}'),
                Text('Surat Lulus Tasmi\': $lulusCount surat'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () async {
            final bytes = await ReportPdfService.buildRaporSantriPdf(
              namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
              namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
              ttdImagePath: _profile?['ttd_image_path'] as String?,
              namaSantri: s['nama'] as String,
              namaWali: s['nama_wali'] as String,
              levelBacaan: s['level_bacaan'] as String,
              nilaiTajwid: s['nilai_tajwid_terakhir'] as String,
              catatanRapor: s['catatan_rapor'] as String?,
              recentSetoran: _setoranList,
              totalLulusTasmi: lulusCount,
            );
            final dir = await getTemporaryDirectory();
            final file = File(p.join(dir.path, 'Rapor_${s['nama']}.pdf'));
            await file.writeAsBytes(bytes);
            await SharePlus.instance.share(
              ShareParams(
                files: [XFile(file.path)],
                text: 'Rapor QALUNA ${s['nama']}',
              ),
            );
          },
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Bagikan Rapor PDF (Offline-First)'),
        ),
        if (raporWebUrl != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: raporWebUrl));
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tautan Rapor Web privat (#token) disalin')),
              );
            },
            icon: const Icon(Icons.link),
            label: const Text('Salin Link Rapor Web (#token=...)'),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Riwayat Setoran Terakhir', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ..._setoranList.take(10).map((r) => Card(
              child: ListTile(
                title: Text('${r['surat_atau_jilid']} (${r['ayat_atau_halaman']})'),
                subtitle: Text('${(r['tanggal_waktu'] as String).split('T').first} • ${r['nilai_kelancaran']} (${r['nilai_tajwid']})'),
              ),
            )),
      ],
    );
  }

  Widget _buildW3PetaDanPiagam() {
    final s = _selectedSantri!;
    final byNomor = {for (final p in _progresList) p['nomor_surat'] as int: p};
    final surahList = _showAll114Surah ? SurahLookup.all : SurahLookup.juz30;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _showAll114Surah ? 'Peta 114 Surat Al-Qur\'an' : 'Peta 37 Surat Juz 30',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final bytes = await ReportPdfService.buildPiagamKhatamPdf(
                  namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
                  namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
                  ttdImagePath: _profile?['ttd_image_path'] as String?,
                  namaSantri: s['nama'] as String,
                  predikat: 'Mumtaz (${s['nilai_tajwid_terakhir']})',
                  tanggalLulus: TpqRepository.todayYmd(),
                  capaianKhatam: s['level_bacaan'] as String,
                );
                final dir = await getTemporaryDirectory();
                final file = File(p.join(dir.path, 'Piagam_${s['nama']}.pdf'));
                await file.writeAsBytes(bytes);
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(file.path)],
                    text: 'Piagam Khatam ${s['nama']}',
                  ),
                );
              },
              icon: const QalunaVectorIcon(QalunaIconName.icPiagamKhatam, size: 20),
              label: const Text('Piagam PDF'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Juz 30 (37 Surat)')),
            ButtonSegment(value: true, label: Text('Semua (114 Surat)')),
          ],
          selected: {_showAll114Surah},
          onSelectionChanged: (val) => setState(() => _showAll114Surah = val.first),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 22 + MediaQuery.textScalerOf(context).scale(34),
          ),
          itemCount: surahList.length,
          itemBuilder: (context, idx) {
            final surah = surahList[idx];
            final row = byNomor[surah.nomor];
            final status = (row?['status_hafalan'] as String?) ?? 'BELUM';
            final achievedAyat = (row?['ayat_tercapai'] as int?) ?? 0;
            final totalAyat = (row?['jumlah_ayat'] as int?) ?? surah.jumlahAyat;
            final ratio = totalAyat > 0 ? (achievedAyat / totalAyat).clamp(0.0, 1.0) : 0.0;
            final pct = (ratio * 100).round();
            final due = row != null &&
                MurajaahService.isMurajaahDue(
                  statusHafalan: status,
                  jadwalMurajaahBerikutnya: row['jadwal_murajaah_berikutnya'] as String?,
                );
            final bg = due
                ? TPQTokens.surfaceSoftCoral
                : status == 'LULUS_TASMI'
                    ? TPQTokens.surfaceSoftEmerald
                    : status == 'PROSES'
                        ? TPQTokens.surfaceSoftGold
                        : TPQTokens.surfaceSoftGray;
            return InkWell(
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('${surah.nomor}. ${surah.nama}'),
                    content: Text(
                      'Progres Ayat: $achievedAyat / $totalAyat ayat ($pct%)\n'
                      'Rincian: ${row?['ayat_rentang'] ?? 'Belum disetor'}\n'
                      'Juz: ${surah.juzAwal}\n'
                      'Status: ${due ? "Jatuh Tempo Murajaah" : status}\n'
                      'Tanggal Lulus: ${row?['tanggal_lulus'] ?? "-"}\n'
                      'Jadwal Murajaah: ${row?['jadwal_murajaah_berikutnya'] ?? "-"}',
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
                    ],
                  ),
                );
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TPQTokens.borderCard),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      surah.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      due
                          ? 'MURAJAAH'
                          : status == 'LULUS_TASMI'
                              ? 'Tuntas ($totalAyat)'
                              : achievedAyat > 0
                                  ? '$achievedAyat/$totalAyat ($pct%)'
                                  : 'Belum',
                      style: const TextStyle(fontSize: 9.5, color: TPQTokens.textMuted, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: Colors.white.withValues(alpha: 0.7),
                      color: due
                          ? TPQTokens.brandCoralText
                          : status == 'LULUS_TASMI'
                              ? TPQTokens.brandGreenCta
                              : TPQTokens.brandAmberText,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildW4BayarInfaq() {
    final openBill = _tagihanSantri.where((t) => t['status_pembayaran'] != 'LUNAS').firstOrNull;
    if (openBill == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: EmptyStateCard(
          icon: Icons.verified,
          title: 'Infaq Sudah Lunas',
          message: 'Tidak ada tagihan infaq terbuka untuk ananda saat ini.',
        ),
      );
    }

    final nominalUnik = openBill['nominal_qris_unik'] as int;
    final staticQris = (_profile?['qris_static_payload'] as String?) ?? '';
    final qrisImgPath = (_profile?['qris_image_path'] as String?) ?? '';
    final hasUploadedImage = qrisImgPath.isNotEmpty && File(qrisImgPath).existsSync();
    final qrisMode = (_profile?['qris_mode'] as String?) ?? 'STATIS';
    String? qrData;
    if (staticQris.isNotEmpty && QrisService.isValidQrisPayload(staticQris)) {
      qrData = qrisMode == 'DINAMIS_UNIK'
          ? QrisService.convertStaticToDynamicQris(staticQris, nominalUnik)
          : staticQris;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Tagihan Infaq ${openBill['periode_bulan']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  QrisService.formatRupiah(nominalUnik),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: TPQTokens.brandEmeraldDeep,
                  ),
                ),
                const SizedBox(height: 12),
                if (hasUploadedImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(qrisImgPath),
                      height: 240,
                      fit: BoxFit.contain,
                    ),
                  )
                else if (qrData != null)
                  QrImageView(data: qrData, size: 190)
                else
                  const Text(
                    'QRIS Statis TPQ belum diunggah. Silakan transfer nominal unik di atas sesuai rekening/QRIS di musholla.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: TPQTokens.textMuted),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () async {
            final msg =
                "Assalamu'alaikum Bendahara, saya wali dari ${_selectedSantri!['nama']} sudah transfer Infaq ${openBill['periode_bulan']} sebesar ${QrisService.formatRupiah(nominalUnik)}.";
            await Clipboard.setData(ClipboardData(text: msg));
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Teks konfirmasi transfer disalin untuk dikirim ke Bendahara')),
            );
          },
          icon: const Icon(Icons.send),
          label: const Text('Siapkan Bukti Transfer ke WA Bendahara'),
        ),
      ],
    );
  }
}
