import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/label_template.dart';
import '../models/label_element.dart';
import '../models/printer_config.dart';
import '../services/tspl_service.dart';
import '../services/wifi_printer_service.dart';
import '../services/usb_printer_service.dart';

class PrintPreviewScreen extends StatefulWidget {
  final LabelTemplate template;
  final List<LabelElement> elements;
  final String mediaType;
  final int gapMm;
  final PrinterConfig printerConfig;
  final WifiPrinterService wifiService;
  final UsbPrinterService usbService;

  const PrintPreviewScreen({
    super.key,
    required this.template,
    required this.elements,
    required this.mediaType,
    required this.gapMm,
    required this.printerConfig,
    required this.wifiService,
    required this.usbService,
  });

  @override
  State<PrintPreviewScreen> createState() => _PrintPreviewScreenState();
}

class _PrintPreviewScreenState extends State<PrintPreviewScreen> {
  // ── State ────────────────────────────────────────────────────────────────
  int _copies = 1;
  int _rotationDeg = 0; // 0, 90, 180, 270
  bool _isPrinting = false;
  String? _statusMsg;
  bool _statusOk = true;
  final GlobalKey _previewKey = GlobalKey();

  // ── Helpers ──────────────────────────────────────────────────────────────
  static const double _mmToPx = 4.0; // higher fidelity than editor (3.5)

  double get _labelW =>
      (widget.template.isCustom ? 100.0 : widget.template.widthMm) * _mmToPx;
  double get _labelH =>
      (widget.template.isCustom ? 60.0 : widget.template.heightMm) * _mmToPx;

  String get _rotationLabel {
    switch (_rotationDeg) {
      case 0:
        return '0°';
      case 90:
        return '90°';
      case 180:
        return '180°';
      case 270:
        return '270°';
      default:
        return '0°';
    }
  }

  void _cycleRotation() {
    setState(() {
      _rotationDeg = (_rotationDeg + 90) % 360;
    });
  }

  Future<void> _print() async {
    setState(() {
      _isPrinting = true;
      _statusMsg = null;
    });

    try {
      final tsplService = TsplService();
      final commands = tsplService.generateTspl(
        template: widget.template,
        elements: widget.elements,
        mediaType: widget.mediaType,
        gapMm: widget.gapMm,
        copies: _copies,
        rotation: _rotationDeg,
      );

      bool success;
      if (widget.printerConfig.connectionType == ConnectionType.wifi) {
        if (!widget.wifiService.isConnected) {
          setState(() {
            _isPrinting = false;
            _statusMsg = 'Sin conexión WiFi. Conectá primero desde inicio.';
            _statusOk = false;
          });
          return;
        }
        success = await widget.wifiService.sendTspl(commands);
      } else {
        if (!widget.usbService.isConnected) {
          setState(() {
            _isPrinting = false;
            _statusMsg = 'Sin conexión USB. Conectá primero desde inicio.';
            _statusOk = false;
          });
          return;
        }
        success = await widget.usbService.sendTspl(commands);
      }

      setState(() {
        _isPrinting = false;
        _statusMsg = success
            ? '✓ Impresión enviada correctamente'
            : 'Error al enviar a la impresora';
        _statusOk = success;
      });
    } catch (e) {
      setState(() {
        _isPrinting = false;
        _statusMsg = 'Error: $e';
        _statusOk = false;
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final redColor = const Color(0xFFE00000);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0D0D),
        foregroundColor: Colors.white,
        title: Text(
          'VISTA PREVIA',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 20,
            letterSpacing: 2,
            color: redColor,
          ),
        ),
        actions: [
          // Rotation button
          IconButton(
            tooltip: 'Rotar etiqueta ($_rotationLabel)',
            icon: Stack(
              alignment: Alignment.bottomRight,
              children: [
                const Icon(Icons.rotate_90_degrees_cw_outlined, size: 22),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                  decoration: BoxDecoration(
                    color: redColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    _rotationLabel,
                    style: const TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ],
            ),
            onPressed: _cycleRotation,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Preview area ─────────────────────────────────────────────────
          Expanded(
            child: Container(
              color: const Color(0xFF1A1A1A),
              width: double.infinity,
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection:
                      _rotationDeg == 90 || _rotationDeg == 270
                          ? Axis.horizontal
                          : Axis.vertical,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _buildPreviewCard(redColor),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Status bar ───────────────────────────────────────────────────
          if (_statusMsg != null)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: _statusOk
                  ? const Color(0xFF1B4332)
                  : const Color(0xFF4A0000),
              child: Row(
                children: [
                  Icon(
                    _statusOk ? Icons.check_circle : Icons.error,
                    color: _statusOk ? Colors.greenAccent : Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _statusMsg!,
                      style: TextStyle(
                        color: _statusOk
                            ? Colors.greenAccent
                            : Colors.redAccent,
                        fontSize: 13,
                        fontFamily: 'Sansation',
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Bottom control panel ─────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF0D0D0D),
              border: Border(
                top: BorderSide(color: Color(0xFF2A2A2A)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Template info row
                Row(
                  children: [
                    Icon(Icons.label_outline,
                        color: redColor, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      widget.template.name,
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontFamily: 'Sansation'),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.template.widthMm.toInt()}×'
                      '${widget.template.heightMm.toInt()} mm',
                      style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                          fontFamily: 'Sansation'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Copies row
                Row(
                  children: [
                    const Text(
                      'Copias:',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontFamily: 'Sansation'),
                    ),
                    const SizedBox(width: 12),
                    _CopiesControl(
                      value: _copies,
                      onChanged: (v) => setState(() => _copies = v),
                    ),
                    const Spacer(),
                    // Printer icon badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF333333)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.printerConfig.connectionType ==
                                    ConnectionType.wifi
                                ? Icons.wifi
                                : Icons.usb,
                            color: Colors.white38,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.printerConfig.name,
                            style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontFamily: 'Sansation'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Print button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: redColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF5A0000),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _isPrinting ? null : _print,
                    icon: _isPrinting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.print, size: 20),
                    label: Text(
                      _isPrinting
                          ? 'ENVIANDO...'
                          : 'IMPRIMIR${_copies > 1 ? ' × $_copies' : ''}',
                      style: const TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 18,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Preview card with shadow / rotation ──────────────────────────────────
  Widget _buildPreviewCard(Color redColor) {
    final labelW = _labelW;
    final labelH = _labelH;

    // Determine which dimensions apply after rotation
    final bool swapped = _rotationDeg == 90 || _rotationDeg == 270;
    final double displayW = swapped ? labelH : labelW;
    final double displayH = swapped ? labelW : labelH;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Rotation indicator
        if (_rotationDeg != 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.rotate_90_degrees_cw, color: redColor, size: 14),
                const SizedBox(width: 4),
                Text(
                  'Rotación $_rotationLabel aplicada',
                  style: TextStyle(
                    color: redColor,
                    fontSize: 11,
                    fontFamily: 'Sansation',
                  ),
                ),
              ],
            ),
          ),

        // Label preview
        Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 20,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Transform.rotate(
            angle: _rotationDeg * 3.14159265 / 180,
            child: RepaintBoundary(
              key: _previewKey,
              child: Container(
                width: labelW,
                height: labelH,
                decoration: const BoxDecoration(
                  color: Colors.white,
                ),
                child: CustomPaint(
                  painter: _LabelPreviewPainter(
                    elements: widget.elements,
                    widthMm: widget.template.isCustom
                        ? 100.0
                        : widget.template.widthMm,
                    heightMm: widget.template.isCustom
                        ? 60.0
                        : widget.template.heightMm,
                    mmToPx: _mmToPx,
                  ),
                  size: Size(labelW, labelH),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Size hint below preview
        Text(
          '${displayW.toInt()} × ${displayH.toInt()} px en pantalla',
          style: const TextStyle(
              color: Colors.white24,
              fontSize: 10,
              fontFamily: 'Sansation'),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Copies control widget
// ════════════════════════════════════════════════════════════════════════════

class _CopiesControl extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _CopiesControl({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final redColor = const Color(0xFFE00000);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.remove, () {
          if (value > 1) onChanged(value - 1);
        }, redColor),
        Container(
          width: 44,
          alignment: Alignment.center,
          child: Text(
            '$value',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontFamily: 'BebasNeue',
                letterSpacing: 1),
          ),
        ),
        _btn(Icons.add, () {
          if (value < 99) onChanged(value + 1);
        }, redColor),
      ],
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap, Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Label preview painter — high-fidelity render
// ════════════════════════════════════════════════════════════════════════════

class _LabelPreviewPainter extends CustomPainter {
  final List<LabelElement> elements;
  final double widthMm;
  final double heightMm;
  final double mmToPx;

  const _LabelPreviewPainter({
    required this.elements,
    required this.widthMm,
    required this.heightMm,
    required this.mmToPx,
  });

  double _mm(double mm) => mm * mmToPx;

  @override
  void paint(Canvas canvas, Size size) {
    // White background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white,
    );

    // Draw each element
    for (final el in elements) {
      final x = _mm(el.xMm);
      final y = _mm(el.yMm);
      final w = _mm(el.widthMm);
      final h = _mm(el.heightMm);
      final rect = Rect.fromLTWH(x, y, w, h);

      switch (el.type) {
        case ElementType.text:
          _drawText(canvas, el, rect);
          break;
        case ElementType.barcode:
          _drawBarcode(canvas, el, rect);
          break;
        case ElementType.qrCode:
          _drawQr(canvas, el, rect);
          break;
        case ElementType.image:
          _drawImagePlaceholder(canvas, rect);
          break;
        case ElementType.rectangle:
          _drawRect(canvas, el, rect);
          break;
        case ElementType.line:
          _drawLine(canvas, el, rect);
          break;
        case ElementType.dateTime:
          _drawDateTime(canvas, el, rect);
          break;
      }
    }
  }

  void _drawText(Canvas canvas, LabelElement el, Rect rect) {
    final tp = TextPainter(
      text: TextSpan(
        text: el.content.isEmpty ? 'Texto' : el.content,
        style: TextStyle(
          color: Colors.black,
          fontSize: ((el.fontSize ?? 24) * mmToPx * 0.9).clamp(8.0, 60.0),
          fontWeight: el.bold ? FontWeight.bold : FontWeight.normal,
          fontStyle: el.italic ? FontStyle.italic : FontStyle.normal,
          fontFamily: 'Sansation',
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: null,
    );
    tp.layout(maxWidth: rect.width);
    tp.paint(canvas, rect.topLeft);
  }

  void _drawDateTime(Canvas canvas, LabelElement el, Rect rect) {
    final now = DateTime.now();
    final fmt = el.content.isEmpty ? 'dd/MM/yyyy HH:mm' : el.content;
    // Simple date formatting
    String text = fmt
        .replaceAll('dd', now.day.toString().padLeft(2, '0'))
        .replaceAll('MM', now.month.toString().padLeft(2, '0'))
        .replaceAll('yyyy', now.year.toString())
        .replaceAll('HH', now.hour.toString().padLeft(2, '0'))
        .replaceAll('mm', now.minute.toString().padLeft(2, '0'));

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.black,
          fontSize: ((el.fontSize ?? 24) * mmToPx * 0.9).clamp(8.0, 60.0),
          fontFamily: 'Sansation',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout(maxWidth: rect.width);
    tp.paint(canvas, rect.topLeft);
  }

  void _drawBarcode(Canvas canvas, LabelElement el, Rect rect) {
    final paint = Paint()..color = Colors.black;
    final lightPaint = Paint()..color = const Color(0xFFE8E8E8);

    // Barcode area background
    canvas.drawRect(rect, Paint()..color = Colors.white);

    // Pseudo-barcode bars
    final seed = (el.content.isEmpty ? 'barcode' : el.content).hashCode.abs();
    final barCount = 40;
    final barW = rect.width / barCount;
    var r = seed;
    for (int i = 0; i < barCount; i++) {
      r = (r * 1664525 + 1013904223) & 0xFFFFFFFF;
      final isBlack = (r % 3) != 0;
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + i * barW,
          rect.top,
          barW,
          rect.height * 0.82,
        ),
        isBlack ? paint : lightPaint,
      );
    }

    // Label text at bottom
    final tp = TextPainter(
      text: TextSpan(
        text: el.content.isEmpty ? '0000000000' : el.content,
        style: const TextStyle(
            color: Colors.black, fontSize: 8, fontFamily: 'Sansation'),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout(maxWidth: rect.width);
    tp.paint(
      canvas,
      Offset(
        rect.left + (rect.width - tp.width) / 2,
        rect.bottom - tp.height,
      ),
    );
  }

  void _drawQr(Canvas canvas, LabelElement el, Rect rect) {
    final paint = Paint()..color = Colors.black;
    final size = rect.shortestSide;
    final cellSize = size / 10;
    final ox = rect.left + (rect.width - size) / 2;
    final oy = rect.top + (rect.height - size) / 2;

    // Simple QR-like pattern (finder corners)
    void drawFinder(double fx, double fy) {
      // Outer 7×7 square
      canvas.drawRect(
        Rect.fromLTWH(fx, fy, cellSize * 7, cellSize * 7),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTWH(
            fx + cellSize, fy + cellSize, cellSize * 5, cellSize * 5),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(
            fx + cellSize * 2, fy + cellSize * 2, cellSize * 3, cellSize * 3),
        paint,
      );
    }

    drawFinder(ox, oy);
    drawFinder(ox + cellSize * 3, oy);
    drawFinder(ox, oy + cellSize * 3);

    // Random interior dots based on content hash
    var r = (el.content.isEmpty ? 'qr' : el.content).hashCode.abs();
    for (int row = 0; row < 10; row++) {
      for (int col = 0; col < 10; col++) {
        // Skip finder zones
        if ((row < 7 && col < 7) ||
            (row < 7 && col >= 3) ||
            (row >= 3 && col < 7)) continue;
        r = (r * 6364136223846793005 + 1442695040888963407) & 0xFFFFFFFF;
        if (r % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(
                ox + col * cellSize, oy + row * cellSize, cellSize, cellSize),
            paint,
          );
        }
      }
    }
  }

  void _drawImagePlaceholder(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFFF0F0F0));
    final paint = Paint()
      ..color = const Color(0xFFCCCCCC)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, paint);
    // Cross
    canvas.drawLine(rect.topLeft, rect.bottomRight,
        Paint()..color = const Color(0xFFCCCCCC)..strokeWidth = 1);
    canvas.drawLine(rect.topRight, rect.bottomLeft,
        Paint()..color = const Color(0xFFCCCCCC)..strokeWidth = 1);
    // Icon text
    final tp = TextPainter(
      text: const TextSpan(
        text: '🖼',
        style: TextStyle(fontSize: 16),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(
      canvas,
      Offset(
        rect.left + (rect.width - tp.width) / 2,
        rect.top + (rect.height - tp.height) / 2,
      ),
    );
  }

  void _drawRect(Canvas canvas, LabelElement el, Rect rect) {
    final stroke = (el.lineWidth * mmToPx).clamp(0.5, 8.0);
    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.black
        ..strokeWidth = stroke
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawLine(Canvas canvas, LabelElement el, Rect rect) {
    final stroke = (el.lineWidth * mmToPx).clamp(0.5, 8.0);
    canvas.drawLine(
      rect.topLeft,
      rect.bottomRight,
      Paint()
        ..color = Colors.black
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_LabelPreviewPainter old) =>
      old.elements != elements ||
      old.widthMm != widthMm ||
      old.heightMm != heightMm;
}
