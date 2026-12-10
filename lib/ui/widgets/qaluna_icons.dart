import 'package:flutter/material.dart';

class _QPathSpec {
  final String d;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
  const _QPathSpec(this.d, this.fill, this.stroke, this.strokeWidth);
}

enum QalunaIconName {
  icAbsenKelas,
  icAlumniLulus,
  icAntreanMengaji,
  icBukuKas,
  icExcelImport,
  icGoogleDrive,
  icGuruPengganti,
  icKontakHp,
  icKpiHadir,
  icKpiInfaq,
  icKpiKelasKosong,
  icKpiMengaji,
  icKunciPin,
  icLiburTpq,
  icMateriDoa,
  icMateriSholat,
  icMurajaah,
  icOfflineSync,
  icPetaHafalan,
  icPiagamKhatam,
  icQrisScan,
  icRaporPdf,
  icRecoveryKey,
  icRekamSuara,
  icRoleKepala,
  icRoleMentor,
  icRoleUstadz,
  icRoleWali,
  icUangBelanja,
  icUangMasuk,
  icVerifikasiKakak,
  icWhatsappKirim,
}

const Map<QalunaIconName, List<_QPathSpec>> _kQalunaIconSpecs = {
  QalunaIconName.icAbsenKelas: [
    _QPathSpec('M5.5 5.5C5.5 4.7 6.2 4 7 4H17C17.8 4 18.5 4.7 18.5 5.5V19.5C18.5 20.3 17.8 21 17 21H7C6.2 21 5.5 20.3 5.5 19.5V5.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M9 4H15V6H9V4Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M9 4.5H7C6.2 4.5 5.5 5.2 5.5 6V19.5C5.5 20.3 6.2 21 7 21H17C17.8 21 18.5 20.3 18.5 19.5V6C18.5 5.2 17.8 4.5 17 4.5H15', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M9 11.5L10.3 12.8L12.5 10.5M14 11.8H15.5M9 16L10.3 17.3L12.5 15M14 16.3H15.5', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icAlumniLulus: [
    _QPathSpec('M12 5L21 9.5L12 14L3 9.5L12 5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M6.5 11.5V16C6.5 17.5 9 19 12 19C15 19 17.5 17.5 17.5 16V11.5L12 14.2L6.5 11.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M12 5L21 9.5L12 14L3 9.5L12 5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M6.5 11.5V16C6.5 17.5 9 19 12 19C15 19 17.5 17.5 17.5 16V11.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M20 10V15.5', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icAntreanMengaji: [
    _QPathSpec('M16.5 20.5C18.7 20.5 20.5 18.7 20.5 16.5C20.5 14.3 18.7 12.5 16.5 12.5C14.3 12.5 12.5 14.3 12.5 16.5C12.5 18.7 14.3 20.5 16.5 20.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M4 6.5H17M4 11.5H13M4 16.5H10', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M16.5 20.5C18.7 20.5 20.5 18.7 20.5 16.5C20.5 14.3 18.7 12.5 16.5 12.5C14.3 12.5 12.5 14.3 12.5 16.5C12.5 18.7 14.3 20.5 16.5 20.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M16.5 14.8V16.7L17.8 17.5', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icBukuKas: [
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H17.5C18.3 3 19 3.7 19 4.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 15.5C13.9 15.5 15.5 13.9 15.5 12C15.5 10.1 13.9 8.5 12 8.5C10.1 8.5 8.5 10.1 8.5 12C8.5 13.9 10.1 15.5 12 15.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H17.5C18.3 3 19 3.7 19 4.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M8 3V21', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M13.5 15.5C15.2 15.5 16.5 14.2 16.5 12.5C16.5 10.8 15.2 9.5 13.5 9.5C11.8 9.5 10.5 10.8 10.5 12.5C10.5 14.2 11.8 15.5 13.5 15.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M13.5 11V14', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icExcelImport: [
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H14.5L19 7.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H14.5L19 7.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M14 3V8H19', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M8.5 12H15.5M8.5 15.5H15.5M12 10.5V17.5', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icGoogleDrive: [
    _QPathSpec('M6.5 18.5H17.5C19.7 18.5 21 16.9 21 15C21 13.3 19.7 11.9 18 11.6C17.6 8.4 14.9 6 11.6 6C8.6 6 6.1 8.1 5.6 11C3.9 11.5 3 13 3 14.8C3 16.9 4.5 18.5 6.5 18.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M6.5 18.5H17.5C19.7 18.5 21 16.9 21 15C21 13.3 19.7 11.9 18 11.6C17.6 8.4 14.9 6 11.6 6C8.6 6 6.1 8.1 5.6 11C3.9 11.5 3 13 3 14.8C3 16.9 4.5 18.5 6.5 18.5Z', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M12 16V11M9.5 13.2L12 10.8L14.5 13.2', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icGuruPengganti: [
    _QPathSpec('M8 10.5C9.7 10.5 11 9.2 11 7.5C11 5.8 9.7 4.5 8 4.5C6.3 4.5 5 5.8 5 7.5C5 9.2 6.3 10.5 8 10.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M16.5 13C18.2 13 19.5 11.7 19.5 10C19.5 8.3 18.2 7 16.5 7C14.8 7 13.5 8.3 13.5 10C13.5 11.7 14.8 13 16.5 13Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M8 10.5C9.7 10.5 11 9.2 11 7.5C11 5.8 9.7 4.5 8 4.5C6.3 4.5 5 5.8 5 7.5C5 9.2 6.3 10.5 8 10.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M3.5 17C3.5 14.8 5.5 13.5 8 13.5C9.5 13.5 10.8 14 11.6 14.9', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M16.5 13C18.2 13 19.5 11.7 19.5 10C19.5 8.3 18.2 7 16.5 7C14.8 7 13.5 8.3 13.5 10C13.5 11.7 14.8 13 16.5 13Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M12.5 19.5C12.5 17.3 14.3 16 16.5 16C18.7 16 20.5 17.3 20.5 19.5', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M13.5 4.5H18M16.5 3L18 4.5L16.5 6', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icKontakHp: [
    _QPathSpec('M5.5 4.5C5.5 3.7 6.2 3 7 3H18C18.8 3 19.5 3.7 19.5 4.5V19.5C19.5 20.3 18.8 21 18 21H7C6.2 21 5.5 20.3 5.5 19.5V4.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M5.5 4.5C5.5 3.7 6.2 3 7 3H18C18.8 3 19.5 3.7 19.5 4.5V19.5C19.5 20.3 18.8 21 18 21H7C6.2 21 5.5 20.3 5.5 19.5V4.5Z', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M4 7.5H6.5M4 12H6.5M4 16.5H6.5', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M12.5 11C13.9 11 15 9.9 15 8.5C15 7.1 13.9 6 12.5 6C11.1 6 10 7.1 10 8.5C10 9.9 11.1 11 12.5 11Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M9 16.8C9.6 15 10.9 14 12.5 14C14.1 14 15.4 15 16 16.8', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icKpiHadir: [
    _QPathSpec('M9.5 11C11.4 11 13 9.4 13 7.5C13 5.6 11.4 4 9.5 4C7.6 4 6 5.6 6 7.5C6 9.4 7.6 11 9.5 11Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M3.5 19.5C3.5 16.5 6.2 14.5 9.5 14.5C11.4 14.5 13.1 15.2 14.2 16.3V19.5H3.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M9.5 11C11.4 11 13 9.4 13 7.5C13 5.6 11.4 4 9.5 4C7.6 4 6 5.6 6 7.5C6 9.4 7.6 11 9.5 11Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M3.5 19.5C3.5 16.5 6.2 14.5 9.5 14.5C11 14.5 12.4 14.9 13.5 15.7', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M15.5 17L17.3 18.8L21 15', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icKpiInfaq: [
    _QPathSpec('M3.5 7.5C3.5 6.1 4.6 5 6 5H17.5C18.9 5 20 6.1 20 7.5V16.5C20 17.9 18.9 19 17.5 19H6C4.6 19 3.5 17.9 3.5 16.5V7.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M15 10.5H20.5V13.5H15C14.2 13.5 13.5 12.8 13.5 12C13.5 11.2 14.2 10.5 15 10.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M3.5 7.5C3.5 6.1 4.6 5 6 5H17.5C18.9 5 20 6.1 20 7.5V10.5M20 13.5V16.5C20 17.9 18.9 19 17.5 19H6C4.6 19 3.5 17.9 3.5 16.5V7.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M15 10.5H20.5V13.5H15C14.2 13.5 13.5 12.8 13.5 12C13.5 11.2 14.2 10.5 15 10.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M7 12.5L8.6 14.1L11.5 11', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icKpiKelasKosong: [
    _QPathSpec('M4 7.5C4 6.1 5.1 5 6.5 5H17.5C18.9 5 20 6.1 20 7.5V17.5C20 18.9 18.9 20 17.5 20H6.5C5.1 20 4 18.9 4 17.5V7.5Z', Color(0xFFFEE2E2), null, 1.8),
    _QPathSpec('M8 3V6M16 3V6M4 9.5H20', null, Color(0xFFDC2626), 1.8),
    _QPathSpec('M4 7.5C4 6.1 5.1 5 6.5 5H17.5C18.9 5 20 6.1 20 7.5V17.5C20 18.9 18.9 20 17.5 20H6.5C5.1 20 4 18.9 4 17.5V7.5Z', null, Color(0xFFDC2626), 1.8),
    _QPathSpec('M12 12.5V15.5M12 17.7V17.9', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icKpiMengaji: [
    _QPathSpec('M3.5 6.5C3.5 5.7 4.2 5 5 5H9.5C10.9 5 12 6.1 12 7.5V18C12 17.2 11.3 16.5 10.5 16.5H5C4.2 16.5 3.5 15.8 3.5 15V6.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M20.5 6.5C20.5 5.7 19.8 5 19 5H14.5C13.1 5 12 6.1 12 7.5V18C12 17.2 12.7 16.5 13.5 16.5H19C19.8 16.5 20.5 15.8 20.5 15V6.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M3.5 6.5C3.5 5.7 4.2 5 5 5H9.5C10.9 5 12 6.1 12 7.5V18C12 17.2 11.3 16.5 10.5 16.5H5C4.2 16.5 3.5 15.8 3.5 15V6.5Z', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M20.5 12.5V6.5C20.5 5.7 19.8 5 19 5H14.5C13.1 5 12 6.1 12 7.5V18', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M15 17.5L16.8 19.3L20.5 15.5', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icKunciPin: [
    _QPathSpec('M5.5 11.5C5.5 10.4 6.4 9.5 7.5 9.5H16.5C17.6 9.5 18.5 10.4 18.5 11.5V18.5C18.5 19.6 17.6 20.5 16.5 20.5H7.5C6.4 20.5 5.5 19.6 5.5 18.5V11.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M8 9.5V7C8 4.8 9.8 3 12 3C14.2 3 16 4.8 16 7V9.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M5.5 11.5C5.5 10.4 6.4 9.5 7.5 9.5H16.5C17.6 9.5 18.5 10.4 18.5 11.5V18.5C18.5 19.6 17.6 20.5 16.5 20.5H7.5C6.4 20.5 5.5 19.6 5.5 18.5V11.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12 13.5V16.5', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M12 13.5C12.6 13.5 13 13.1 13 12.5C13 11.9 12.6 11.5 12 11.5C11.4 11.5 11 11.9 11 12.5C11 13.1 11.4 13.5 12 13.5Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icLiburTpq: [
    _QPathSpec('M4 7.5C4 6.1 5.1 5 6.5 5H17.5C18.9 5 20 6.1 20 7.5V17.5C20 18.9 18.9 20 17.5 20H6.5C5.1 20 4 18.9 4 17.5V7.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M8 3V6M16 3V6M4 9.5H20', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M4 7.5C4 6.1 5.1 5 6.5 5H17.5C18.9 5 20 6.1 20 7.5V17.5C20 18.9 18.9 20 17.5 20H6.5C5.1 20 4 18.9 4 17.5V7.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M14.5 15.8C13.7 16.4 12.7 16.7 11.6 16.5C10.1 16.2 9.1 14.8 9.3 13.3C9.5 12.3 10.2 11.5 11.2 11.2C10.9 12.3 11.4 13.6 12.5 14.2C13.3 14.6 14 14.6 14.5 14.4V15.8Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icMateriDoa: [
    _QPathSpec('M4.5 14.5C4.5 13.1 5.6 12 7 12H10.5V17.5C10.5 18.6 9.6 19.5 8.5 19.5H6.5C5.4 19.5 4.5 18.6 4.5 17.5V14.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M19.5 14.5C19.5 13.1 18.4 12 17 12H13.5V17.5C13.5 18.6 14.4 19.5 15.5 19.5H17.5C18.6 19.5 19.5 18.6 19.5 17.5V14.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M10.5 19.5V11C10.5 9.9 9.6 9 8.5 9C7.4 9 6.5 9.9 6.5 11V13.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M6.5 12.5C5.4 12.5 4.5 13.4 4.5 14.5V17C4.5 18.4 5.6 19.5 7 19.5H10.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M13.5 19.5V11C13.5 9.9 14.4 9 15.5 9C16.6 9 17.5 9.9 17.5 11V13.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M17.5 12.5C18.6 12.5 19.5 13.4 19.5 14.5V17C19.5 18.4 18.4 19.5 17 19.5H13.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12 4.5V6.5M9.5 5.5L10.3 6.8M14.5 5.5L13.7 6.8', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icMateriSholat: [
    _QPathSpec('M6 12.5C6 9.5 9 7.8 12 5.5C15 7.8 18 9.5 18 12.5V20H6V12.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M10 20V16C10 14.9 10.9 14 12 14C13.1 14 14 14.9 14 16V20H10Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M12 3V5.5', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M6 12.5C6 9.5 9 7.8 12 5.5C15 7.8 18 9.5 18 12.5V20H6V12.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M3.5 20H20.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M10 20V16C10 14.9 10.9 14 12 14C13.1 14 14 14.9 14 16V20', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icMurajaah: [
    _QPathSpec('M12 17.5C15 17.5 17.5 15 17.5 12C17.5 9 15 6.5 12 6.5C9 6.5 6.5 9 6.5 12C6.5 15 9 17.5 12 17.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M19.5 12C19.5 7.9 16.1 4.5 12 4.5C9.1 4.5 6.5 6.2 5.3 8.6', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M4.5 5.5V9H8', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M4.5 12C4.5 16.1 7.9 19.5 12 19.5C14.9 19.5 17.5 17.8 18.7 15.4', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M19.5 18.5V15H16', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M12 9.5L12.7 11.1L14.4 11.3L13.1 12.4L13.5 14.1L12 13.2L10.5 14.1L10.9 12.4L9.6 11.3L11.3 11.1L12 9.5Z', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icOfflineSync: [
    _QPathSpec('M4 5.5C4 4.7 4.7 4 5.5 4H10C10.8 4 11.5 4.7 11.5 5.5V15.5C11.5 16.3 10.8 17 10 17H5.5C4.7 17 4 16.3 4 15.5V5.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12.5 8.5C12.5 7.7 13.2 7 14 7H18.5C19.3 7 20 7.7 20 8.5V18.5C20 19.3 19.3 20 18.5 20H14C13.2 20 12.5 19.3 12.5 18.5V8.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M4 5.5C4 4.7 4.7 4 5.5 4H10C10.8 4 11.5 4.7 11.5 5.5V15.5C11.5 16.3 10.8 17 10 17H5.5C4.7 17 4 16.3 4 15.5V5.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12.5 8.5C12.5 7.7 13.2 7 14 7H18.5C19.3 7 20 7.7 20 8.5V18.5C20 19.3 19.3 20 18.5 20H14C13.2 20 12.5 19.3 12.5 18.5V8.5Z', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M14.5 4.5H18M16.5 3L18 4.5L16.5 6', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M9.5 19.5H6M7.5 18L6 19.5L7.5 21', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icPetaHafalan: [
    _QPathSpec('M4 4.5H10V10.5H4V4.5ZM14 4.5H20V10.5H14V4.5ZM4 13.5H10V19.5H4V13.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M14 13.5H20V19.5H14V13.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M4.5 5.5C4.5 4.9 4.9 4.5 5.5 4.5H9.5C10.1 4.5 10.5 4.9 10.5 5.5V9.5C10.5 10.1 10.1 10.5 9.5 10.5H5.5C4.9 10.5 4.5 10.1 4.5 9.5V5.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M13.5 5.5C13.5 4.9 13.9 4.5 14.5 4.5H18.5C19.1 4.5 19.5 4.9 19.5 5.5V9.5C19.5 10.1 19.1 10.5 18.5 10.5H14.5C13.9 10.5 13.5 10.1 13.5 9.5V5.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M4.5 14.5C4.5 13.9 4.9 13.5 5.5 13.5H9.5C10.1 13.5 10.5 13.9 10.5 14.5V18.5C10.5 19.1 10.1 19.5 9.5 19.5H5.5C4.9 19.5 4.5 19.1 4.5 18.5V14.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M14.5 16.7L16.1 18.3L19.3 15', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icPiagamKhatam: [
    _QPathSpec('M12 3L14.5 5.5H18V9L20.5 11.5L18 14V17.5H14.5L12 20L9.5 17.5H6V14L3.5 11.5L6 9V5.5H9.5L12 3Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M12 14.5C13.7 14.5 15 13.2 15 11.5C15 9.8 13.7 8.5 12 8.5C10.3 8.5 9 9.8 9 11.5C9 13.2 10.3 14.5 12 14.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 3L14.5 5.5H18V9L20.5 11.5L18 14V17.5H14.5L12 20L9.5 17.5H6V14L3.5 11.5L6 9V5.5H9.5L12 3Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M10 11.5L11.4 12.9L14.2 10.1', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icQrisScan: [
    _QPathSpec('M6.5 6.5H10.5V10.5H6.5V6.5ZM13.5 6.5H17.5V10.5H13.5V6.5ZM6.5 13.5H10.5V17.5H6.5V13.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M14 14H17.5V17.5H14V14Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M3.5 7.5V5.5C3.5 4.4 4.4 3.5 5.5 3.5H7.5M16.5 3.5H18.5C19.6 3.5 20.5 4.4 20.5 5.5V7.5M20.5 16.5V18.5C20.5 19.6 19.6 20.5 18.5 20.5H16.5M7.5 20.5H5.5C4.4 20.5 3.5 19.6 3.5 18.5V16.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M7 7H10.5V10.5H7V7ZM13.5 7H17V10.5H13.5V7ZM7 13.5H10.5V17H7V13.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M14 14H17V17H14V14Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRaporPdf: [
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H14.5L19 7.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H14.5L19 7.5V19.5C19 20.3 18.3 21 17.5 21H6.5C5.7 21 5 20.3 5 19.5V4.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M14 3V8H19', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M9 16.5V13.5M12 16.5V11M15 16.5V14.5', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRecoveryKey: [
    _QPathSpec('M8.5 15.5C11 15.5 13 13.5 13 11C13 8.5 11 6.5 8.5 6.5C6 6.5 4 8.5 4 11C4 13.5 6 15.5 8.5 15.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M8.5 15.5C11 15.5 13 13.5 13 11C13 8.5 11 6.5 8.5 6.5C6 6.5 4 8.5 4 11C4 13.5 6 15.5 8.5 15.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M13 11H20.5M17.5 11V14M20 11V13.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M8.5 11.5C8.8 11.5 9 11.3 9 11C9 10.7 8.8 10.5 8.5 10.5C8.2 10.5 8 10.7 8 11C8 11.3 8.2 11.5 8.5 11.5Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRekamSuara: [
    _QPathSpec('M9 6.5C9 4.8 10.3 3.5 12 3.5C13.7 3.5 15 4.8 15 6.5V11.5C15 13.2 13.7 14.5 12 14.5C10.3 14.5 9 13.2 9 11.5V6.5Z', Color(0xFFDBEAFE), null, 1.8),
    _QPathSpec('M9 6.5C9 4.8 10.3 3.5 12 3.5C13.7 3.5 15 4.8 15 6.5V11.5C15 13.2 13.7 14.5 12 14.5C10.3 14.5 9 13.2 9 11.5V6.5Z', null, Color(0xFF2563EB), 1.8),
    _QPathSpec('M6.5 11.5C6.5 14.5 9 17 12 17C15 17 17.5 14.5 17.5 11.5M12 17V20.5M9 20.5H15', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M4 8.5V11.5M20 8.5V11.5', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRoleKepala: [
    _QPathSpec('M12 2.5L4.5 5.5V11.5C4.5 16.2 7.7 20.1 12 21.5C16.3 20.1 19.5 16.2 19.5 11.5V5.5L12 2.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 7.5L13.3 10.2L16.2 10.6L14.1 12.6L14.6 15.5L12 14.1L9.4 15.5L9.9 12.6L7.8 10.6L10.7 10.2L12 7.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M12 2.5L4.5 5.5V11.5C4.5 16.2 7.7 20.1 12 21.5C16.3 20.1 19.5 16.2 19.5 11.5V5.5L12 2.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12 8L13.2 10.4L15.8 10.8L13.9 12.6L14.4 15.2L12 13.9L9.6 15.2L10.1 12.6L8.2 10.8L10.8 10.4L12 8Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRoleMentor: [
    _QPathSpec('M9 11.5C11.2 11.5 13 9.7 13 7.5C13 5.3 11.2 3.5 9 3.5C6.8 3.5 5 5.3 5 7.5C5 9.7 6.8 11.5 9 11.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M3 19.5C3 16.5 5.7 14.5 9 14.5C12.3 14.5 15 16.5 15 19.5V20.5H3V19.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M9 11.5C11.2 11.5 13 9.7 13 7.5C13 5.3 11.2 3.5 9 3.5C6.8 3.5 5 5.3 5 7.5C5 9.7 6.8 11.5 9 11.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M3 20C3 16.7 5.7 14.5 9 14.5C12.3 14.5 15 16.7 15 20', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M17.5 6.5L18.3 8.4L20.3 8.6L18.8 9.9L19.2 11.9L17.5 10.8L15.8 11.9L16.2 9.9L14.7 8.6L16.7 8.4L17.5 6.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M16.5 15C18.8 15.4 20.5 17.2 20.5 19.8', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icRoleUstadz: [
    _QPathSpec('M3 7.5C3 6.7 3.7 6 4.5 6H9C10.7 6 12 7.3 12 9V19.5C12 18.4 11.1 17.5 10 17.5H4.5C3.7 17.5 3 16.8 3 16V7.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M21 7.5C21 6.7 20.3 6 19.5 6H15C13.3 6 12 7.3 12 9V19.5C12 18.4 12.9 17.5 14 17.5H19.5C20.3 17.5 21 16.8 21 16V7.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M3 7.5C3 6.7 3.7 6 4.5 6H9C10.7 6 12 7.3 12 9V19.5C12 18.4 11.1 17.5 10 17.5H4.5C3.7 17.5 3 16.8 3 16V7.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M21 7.5C21 6.7 20.3 6 19.5 6H15C13.3 6 12 7.3 12 9V19.5C12 18.4 12.9 17.5 14 17.5H19.5C20.3 17.5 21 16.8 21 16V7.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M15.5 3L17.5 5L14 8.5L12 8.5L12 6.5L15.5 3Z', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icRoleWali: [
    _QPathSpec('M12 20.5C12 20.5 4.5 16 4.5 10.2C4.5 7.3 6.8 5.2 9.4 5.2C10.9 5.2 12 6.1 12 6.1C12 6.1 13.1 5.2 14.6 5.2C17.2 5.2 19.5 7.3 19.5 10.2C19.5 16 12 20.5 12 20.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 20.5C12 20.5 4.5 16 4.5 10.2C4.5 7.3 6.8 5.2 9.4 5.2C10.9 5.2 12 6.1 12 6.1C12 6.1 13.1 5.2 14.6 5.2C17.2 5.2 19.5 7.3 19.5 10.2C19.5 16 12 20.5 12 20.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12 9.5C11.1 9.5 10.4 10.2 10.4 11.1C10.4 12 11.1 12.7 12 12.7C12.9 12.7 13.6 12 13.6 11.1', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M9.5 15.2C10.2 14.4 11.1 14 12 14C12.9 14 13.8 14.4 14.5 15.2', null, Color(0xFFD97706), 1.8),
  ],
  QalunaIconName.icUangBelanja: [
    _QPathSpec('M12 20.5C16.7 20.5 20.5 16.7 20.5 12C20.5 7.3 16.7 3.5 12 3.5C7.3 3.5 3.5 7.3 3.5 12C3.5 16.7 7.3 20.5 12 20.5Z', Color(0xFFFEE2E2), null, 1.8),
    _QPathSpec('M12 20.5C16.7 20.5 20.5 16.7 20.5 12C20.5 7.3 16.7 3.5 12 3.5C7.3 3.5 3.5 7.3 3.5 12C3.5 16.7 7.3 20.5 12 20.5Z', null, Color(0xFFDC2626), 1.8),
    _QPathSpec('M12 16V8M8.5 11.5L12 8L15.5 11.5', null, Color(0xFFDC2626), 1.8),
  ],
  QalunaIconName.icUangMasuk: [
    _QPathSpec('M12 20.5C16.7 20.5 20.5 16.7 20.5 12C20.5 7.3 16.7 3.5 12 3.5C7.3 3.5 3.5 7.3 3.5 12C3.5 16.7 7.3 20.5 12 20.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 20.5C16.7 20.5 20.5 16.7 20.5 12C20.5 7.3 16.7 3.5 12 3.5C7.3 3.5 3.5 7.3 3.5 12C3.5 16.7 7.3 20.5 12 20.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M12 8V16M8.5 12.5L12 16L15.5 12.5', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icVerifikasiKakak: [
    _QPathSpec('M5 4.5C5 3.7 5.7 3 6.5 3H15.5C16.3 3 17 3.7 17 4.5V18.5C17 19.3 16.3 20 15.5 20H6.5C5.7 20 5 19.3 5 18.5V4.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M16.5 20.5C18.7 20.5 20.5 18.7 20.5 16.5C20.5 14.3 18.7 12.5 16.5 12.5C14.3 12.5 12.5 14.3 12.5 16.5C12.5 18.7 14.3 20.5 16.5 20.5Z', Color(0xFFFEF3C7), null, 1.8),
    _QPathSpec('M11 20H6.5C5.7 20 5 19.3 5 18.5V4.5C5 3.7 5.7 3 6.5 3H15.5C16.3 3 17 3.7 17 4.5V10.5', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M8.5 7.5H13.5M8.5 11H12', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M16.5 20.5C18.7 20.5 20.5 18.7 20.5 16.5C20.5 14.3 18.7 12.5 16.5 12.5C14.3 12.5 12.5 14.3 12.5 16.5C12.5 18.7 14.3 20.5 16.5 20.5Z', null, Color(0xFFD97706), 1.8),
    _QPathSpec('M14.7 16.6L16 17.9L18.5 15.3', null, Color(0xFF0B5D46), 1.8),
  ],
  QalunaIconName.icWhatsappKirim: [
    _QPathSpec('M12 3.5C7.3 3.5 3.5 7.1 3.5 11.6C3.5 13.2 4 14.7 4.8 16L3.8 20.2L8.2 19.1C9.4 19.6 10.7 19.9 12 19.9C16.7 19.9 20.5 16.3 20.5 11.8C20.5 7.2 16.7 3.5 12 3.5Z', Color(0xFFD1FAE5), null, 1.8),
    _QPathSpec('M12 3.5C7.3 3.5 3.5 7.1 3.5 11.6C3.5 13.2 4 14.7 4.8 16L3.8 20.2L8.2 19.1C9.4 19.6 10.7 19.9 12 19.9C16.7 19.9 20.5 16.3 20.5 11.8C20.5 7.2 16.7 3.5 12 3.5Z', null, Color(0xFF0B5D46), 1.8),
    _QPathSpec('M9 12L15 9.5L13 15L11.5 12.8L9 12Z', null, Color(0xFFD97706), 1.8),
  ],
};

class QalunaVectorIcon extends StatelessWidget {
  final QalunaIconName name;
  final double size;

  const QalunaVectorIcon(this.name, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _QalunaVectorPainter(_kQalunaIconSpecs[name] ?? const []),
      ),
    );
  }
}

class _QalunaVectorPainter extends CustomPainter {
  final List<_QPathSpec> specs;
  _QalunaVectorPainter(this.specs);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);
    for (final s in specs) {
      final path = _parseSvgPath(s.d);
      if (s.fill != null) {
        canvas.drawPath(path, Paint()..color = s.fill!..style = PaintingStyle.fill);
      }
      if (s.stroke != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = s.stroke!
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QalunaVectorPainter oldDelegate) =>
      oldDelegate.specs != specs;
}

Path _parseSvgPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[A-Za-z]|[-+]?(?:\d*\.\d+|\d+)').allMatches(d).map((m) => m.group(0)!).toList();
  int i = 0;
  String cmd = '';
  double cx = 0, cy = 0;
  double num() => double.parse(tokens[i++]);
  bool isNum() => i < tokens.length && !RegExp(r'^[A-Za-z]$').hasMatch(tokens[i]);

  while (i < tokens.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(tokens[i])) {
      cmd = tokens[i++];
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        continue;
      }
    }
    switch (cmd) {
      case 'M':
        cx = num(); cy = num();
        path.moveTo(cx, cy);
        cmd = 'L';
      case 'L':
        cx = num(); cy = num();
        path.lineTo(cx, cy);
      case 'H':
        cx = num();
        path.lineTo(cx, cy);
      case 'V':
        cy = num();
        path.lineTo(cx, cy);
      case 'C':
        final x1 = num(), y1 = num(), x2 = num(), y2 = num();
        cx = num(); cy = num();
        path.cubicTo(x1, y1, x2, y2, cx, cy);
      default:
        if (!isNum()) break;
        i++;
    }
  }
  return path;
}
