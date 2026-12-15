import '../models/label_element.dart';
import '../models/label_template.dart';

/// Generates TSPL commands for Xprinter-compatible label printers.
/// TSPL reference: XP-TT434B / XP-P4401B
class TsplService {
  static const int _dpi = 203;

  /// Convert mm to dots at 203 dpi
  static int mmToDots(double mm) => (mm * _dpi / 25.4).round();

  /// Instance-friendly wrapper used by the print preview screen.
  /// [mediaType] is 'direct' (gap sensor) or 'ribbon' (black mark).
  /// [rotation] is applied on top of each element's own rotation.
  String generateTspl({
    required LabelTemplate template,
    required List<LabelElement> elements,
    required String mediaType,
    required int gapMm,
    int copies = 1,
    int rotation = 0,
  }) {
    final rotatedElements = rotation == 0
        ? elements
        : elements
            .map((e) => e.copyWith(rotation: (e.rotation + rotation) % 360))
            .toList();
    return generateJob(
      template: template,
      elements: rotatedElements,
      copies: copies,
      gapType: mediaType != 'ribbon',
      gapMm: gapMm.toDouble(),
    );
  }

  /// Generate a complete TSPL job for the given template and elements.
  static String generateJob({
    required LabelTemplate template,
    required List<LabelElement> elements,
    int copies = 1,
    bool gapType = true, // true = gap sensor, false = black mark
    double gapMm = 3.0,
    int speed = 4,  // 1–14
    int density = 10, // 0–15
  }) {
    final buf = StringBuffer();

    // ── Setup ──────────────────────────────────────────────────────────────
    buf.writeln('SIZE ${template.widthMm} mm, ${template.heightMm} mm');
    if (gapType) {
      buf.writeln('GAP ${gapMm.toStringAsFixed(1)} mm, 0 mm');
    } else {
      buf.writeln('BLINE 3 mm, 0 mm');
    }
    buf.writeln('SPEED $speed');
    buf.writeln('DENSITY $density');
    buf.writeln('DIRECTION 0,0');
    buf.writeln('REFERENCE 0,0');
    buf.writeln('OFFSET 0 mm');
    buf.writeln('SET PEEL OFF');
    buf.writeln('SET CUTTER OFF');
    buf.writeln('CLS');

    // ── Elements ───────────────────────────────────────────────────────────
    for (final el in elements) {
      _appendElement(buf, el, template);
    }

    // ── Print ──────────────────────────────────────────────────────────────
    buf.writeln('PRINT $copies,1');

    return buf.toString();
  }

  static void _appendElement(
    StringBuffer buf,
    LabelElement el,
    LabelTemplate template,
  ) {
    final x = mmToDots(el.x);
    final y = mmToDots(el.y);
    final rot = _rotationTspl(el.rotation);

    switch (el.type) {
      case ElementType.text:
      case ElementType.dateTime:
        final text = el.type == ElementType.dateTime
            ? _formatDateTime(el.content)
            : el.content;
        final fontSize = _tsplFontSize(el.fontSize ?? 24);
        buf.writeln(
            'TEXT $x,$y,"$fontSize",$rot,1,1,"$text"');
        break;

      case ElementType.barcode:
        final bcType = _tsplBarcodeType(el.barcodeType ?? BarcodeType.code128);
        final hrp = (el.showHumanReadable ?? true) ? 'B' : 'N';
        final h = mmToDots(el.height);
        buf.writeln(
            'BARCODE $x,$y,"$bcType",${h},1,$rot,2,$hrp,"${el.content}"');
        break;

      case ElementType.qrCode:
        buf.writeln('QRCODE $x,$y,H,4,A,$rot,"${el.content}"');
        break;

      case ElementType.rectangle:
        final x2 = mmToDots(el.x + el.width);
        final y2 = mmToDots(el.y + el.height);
        final sw = mmToDots(el.strokeWidth).clamp(1, 20);
        buf.writeln('BOX $x,$y,$x2,$y2,$sw');
        break;

      case ElementType.line:
        final x2 = mmToDots(el.x + el.width);
        final y2 = mmToDots(el.y + el.height);
        final sw = mmToDots(el.strokeWidth).clamp(1, 20);
        buf.writeln('LINE $x,$y,$x2,$y2,$sw');
        break;

      case ElementType.image:
        // Image printing requires bitmap conversion — handled by caller
        // The caller should convert image to 1-bit BMP and use BITMAP command
        if (el.imagePath != null) {
          final w = mmToDots(el.width);
          final h = mmToDots(el.height);
          buf.writeln(
              '// IMAGE at $x,$y size ${w}x${h} - file: ${el.imagePath}');
          // Real implementation: load image, dither to 1-bit, use BITMAP
        }
        break;
    }
  }

  static int _rotationTspl(double deg) {
    if (deg >= 315 || deg < 45) return 0;
    if (deg >= 45 && deg < 135) return 90;
    if (deg >= 135 && deg < 225) return 180;
    return 270;
  }

  static String _tsplFontSize(double pt) {
    // TSPL built-in fonts 1–8 by approximate point size
    if (pt <= 8) return '1';
    if (pt <= 10) return '2';
    if (pt <= 12) return '3';
    if (pt <= 14) return '4';
    if (pt <= 18) return '5';
    if (pt <= 24) return '6';
    if (pt <= 32) return '7';
    return '8';
  }

  static String _tsplBarcodeType(BarcodeType t) {
    switch (t) {
      case BarcodeType.code128:  return '128';
      case BarcodeType.code39:   return '39';
      case BarcodeType.ean13:    return 'EAN13';
      case BarcodeType.ean8:     return 'EAN8';
      case BarcodeType.upca:     return 'UPCA';
      case BarcodeType.upce:     return 'UPCE';
      case BarcodeType.itf14:    return 'ITF14';
      case BarcodeType.dataMatrix: return 'DATAMATRIX';
    }
  }

  static String _formatDateTime(String format) {
    final now = DateTime.now();
    return format
        .replaceAll('DD', now.day.toString().padLeft(2, '0'))
        .replaceAll('MM', now.month.toString().padLeft(2, '0'))
        .replaceAll('YYYY', now.year.toString())
        .replaceAll('HH', now.hour.toString().padLeft(2, '0'))
        .replaceAll('mm', now.minute.toString().padLeft(2, '0'));
  }
}
