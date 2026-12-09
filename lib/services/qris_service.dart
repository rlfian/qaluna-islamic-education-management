import 'package:intl/intl.dart';

class TagihanMatchCandidate {
  final int tagihanId;
  final int santriId;
  final String namaSantri;
  final String periodeBulan;
  final int nominalQrisUnik;
  final int? grupBayarKode;
  final int? combinedGroupTotal;

  const TagihanMatchCandidate({
    required this.tagihanId,
    required this.santriId,
    required this.namaSantri,
    required this.periodeBulan,
    required this.nominalQrisUnik,
    this.grupBayarKode,
    this.combinedGroupTotal,
  });
}

class SmartPasteMatch {
  final TagihanMatchCandidate candidate;
  final int detectedAmount;
  final bool isGroupMatch;
  final double estimatedMdrPercent;

  const SmartPasteMatch({
    required this.candidate,
    required this.detectedAmount,
    required this.isGroupMatch,
    required this.estimatedMdrPercent,
  });
}

class QrisService {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String formatRupiah(int amount) => _idrFormat.format(amount);

  /// CRC-16/CCITT-FALSE (poly 0x1021, init 0xFFFF, no final XOR) per EMVCo QRIS spec.
  static String crc16CcittFalse(String input) {
    var crc = 0xFFFF;
    for (final codeUnit in input.codeUnits) {
      crc ^= (codeUnit & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  /// Parses top-level EMVCo TLV tags in order while preserving unparsed sub-tags.
  static List<({String tag, String value})> parseTopLevelTlv(String payload) {
    final trimmed = payload.trim();
    final result = <({String tag, String value})>[];
    var idx = 0;
    while (idx + 4 <= trimmed.length) {
      final tag = trimmed.substring(idx, idx + 2);
      final lenStr = trimmed.substring(idx + 2, idx + 4);
      final len = int.tryParse(lenStr);
      if (len == null || idx + 4 + len > trimmed.length) {
        throw FormatException('Invalid EMVCo TLV at index $idx');
      }
      final val = trimmed.substring(idx + 4, idx + 4 + len);
      result.add((tag: tag, value: val));
      idx += 4 + len;
    }
    if (idx != trimmed.length) {
      throw const FormatException('Trailing malformed bytes in QRIS payload');
    }
    return result;
  }

  static bool isValidQrisPayload(String payload) {
    try {
      final trimmed = payload.trim();
      if (!trimmed.startsWith('000201') || trimmed.length < 20) return false;
      final crcIdx = trimmed.lastIndexOf('6304');
      if (crcIdx < 0 || crcIdx + 8 != trimmed.length) return false;
      final body = trimmed.substring(0, crcIdx + 4);
      final expected = crc16CcittFalse(body);
      final actual = trimmed.substring(crcIdx + 4).toUpperCase();
      parseTopLevelTlv(trimmed);
      return expected == actual;
    } catch (_) {
      return false;
    }
  }

  /// Converts a static EMVCo QRIS string into a dynamic QRIS with fixed Tag 54 amount
  /// and recomputed Tag 63 CRC-16/CCITT-FALSE.
  static String convertStaticToDynamicQris(String staticPayload, int amountIdr) {
    if (amountIdr <= 0) {
      throw ArgumentError('Nominal QRIS harus lebih dari 0');
    }
    final tlvs = parseTopLevelTlv(staticPayload);
    final updated = <({String tag, String value})>[];
    var hasTag01 = false;
    var inserted54 = false;
    final amountStr = amountIdr.toString();

    for (final entry in tlvs) {
      if (entry.tag == '63') continue; // Recomputed at end
      if (entry.tag == '01') {
        hasTag01 = true;
        updated.add((tag: '01', value: '12'));
        continue;
      }
      if (entry.tag == '54') {
        inserted54 = true;
        updated.add((tag: '54', value: amountStr));
        continue;
      }
      if (!inserted54 && entry.tag.compareTo('54') > 0) {
        inserted54 = true;
        updated.add((tag: '54', value: amountStr));
      }
      updated.add(entry);
    }

    if (!hasTag01) {
      updated.insert(1, (tag: '01', value: '12'));
    }
    if (!inserted54) {
      updated.add((tag: '54', value: amountStr));
    }

    final buffer = StringBuffer();
    for (final entry in updated) {
      final len = entry.value.length.toString().padLeft(2, '0');
      buffer.write('${entry.tag}$len${entry.value}');
    }
    buffer.write('6304');
    final crc = crc16CcittFalse(buffer.toString());
    buffer.write(crc);
    return buffer.toString();
  }

  /// Extracts integer Rupiah amounts from pasted bank/e-wallet mutation text and matches
  /// open bills (individual or combined family) with MDR 0%, 0.3%, or 0.7% tolerance.
  static List<SmartPasteMatch> parseBankMutationSmartPaste(
    String pastedText,
    List<TagihanMatchCandidate> openBills,
  ) {
    final extractedAmounts = _extractAmounts(pastedText);
    if (extractedAmounts.isEmpty || openBills.isEmpty) return const [];

    const mdrRates = [0.0, 0.3, 0.7];
    final matches = <SmartPasteMatch>[];
    final seenTagihan = <int>{};

    for (final amount in extractedAmounts) {
      for (final bill in openBills) {
        if (seenTagihan.contains(bill.tagihanId)) continue;

        // 1. Check combined family total first if present
        if (bill.combinedGroupTotal != null && bill.combinedGroupTotal! > 0) {
          final rate = _matchWithMdr(amount, bill.combinedGroupTotal!, mdrRates);
          if (rate != null) {
            seenTagihan.add(bill.tagihanId);
            matches.add(
              SmartPasteMatch(
                candidate: bill,
                detectedAmount: amount,
                isGroupMatch: true,
                estimatedMdrPercent: rate,
              ),
            );
            continue;
          }
        }

        // 2. Check individual unique bill
        final rate = _matchWithMdr(amount, bill.nominalQrisUnik, mdrRates);
        if (rate != null) {
          seenTagihan.add(bill.tagihanId);
          matches.add(
            SmartPasteMatch(
              candidate: bill,
              detectedAmount: amount,
              isGroupMatch: false,
              estimatedMdrPercent: rate,
            ),
          );
        }
      }
    }
    return matches;
  }

  static double? _matchWithMdr(int received, int expected, List<double> rates) {
    for (final rate in rates) {
      if (rate == 0.0 && received == expected) return 0.0;
      if (rate > 0.0) {
        final net = (expected * (1.0 - rate / 100.0)).round();
        if ((received - net).abs() <= 2) return rate;
      }
    }
    return null;
  }

  static List<int> _extractAmounts(String text) {
    final results = <int>[];
    final regex = RegExp(r'(?:Rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,9})(?:[.,]00)?');
    for (final m in regex.allMatches(text)) {
      final raw = m.group(1);
      if (raw == null) continue;
      final digits = raw.replaceAll(RegExp(r'[.,]'), '');
      final val = int.tryParse(digits);
      if (val != null && val >= 1000 && val <= 100000000) {
        results.add(val);
      }
    }
    return results.toSet().toList();
  }
}
