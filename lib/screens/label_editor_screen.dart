import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';
import '../models/label_element.dart';
import '../models/label_template.dart';
import '../models/printer_config.dart';
import '../services/wifi_printer_service.dart';
import '../services/usb_printer_service.dart';
import 'print_preview_screen.dart';

class LabelEditorScreen extends StatefulWidget {
  final LabelTemplate template;
  final String mediaType;
  final int gapMm;
  final PrinterConfig printerConfig;
  final WifiPrinterService wifiService;
  final UsbPrinterService usbService;

  const LabelEditorScreen({
    super.key,
    required this.template,
    required this.mediaType,
    required this.gapMm,
    required this.printerConfig,
    required this.wifiService,
    required this.usbService,
  });

  @override
  State<LabelEditorScreen> createState() => _LabelEditorScreenState();
}

class _LabelEditorScreenState extends State<LabelEditorScreen> {
  final List<LabelElement> _elements = [];
  String? _selectedId;
  final _uuid = const Uuid();

  // Canvas scaling
  double _scale = 1.0;
  late double _canvasWidthPx;
  late double _canvasHeightPx;
  static const double _mmToPx = 3.5; // screen px per mm for editing view

  // Drag state
  Offset _dragStart = Offset.zero;
  Offset _elementStartPos = Offset.zero;

  // Resize state
  bool _isResizing = false;
  Offset _resizeStart = Offset.zero;
  double _startW = 0;
  double _startH = 0;

  @override
  void initState() {
    super.initState();
    _canvasWidthPx = widget.template.widthMm * _mmToPx;
    _canvasHeightPx = widget.template.heightMm * _mmToPx;
  }

  LabelElement? get _selected =>
      _elements.where((e) => e.id == _selectedId).firstOrNull;

  void _addText() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.text,
        x: 5,
        y: 5,
        width: 40,
        height: 10,
        text: 'Texto',
        fontSize: 24,
        fontBold: false,
        fontItalic: false,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _addBarcode() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.barcode,
        x: 5,
        y: 20,
        width: 60,
        height: 15,
        text: '1234567890',
        barcodeType: BarcodeType.code128,
        barcodeHeight: 15,
        showHumanReadable: true,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _addQr() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.qrCode,
        x: 5,
        y: 20,
        width: 25,
        height: 25,
        text: 'https://forcom.tech',
        qrSize: 5,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _addRectangle() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.rectangle,
        x: 5,
        y: 5,
        width: 30,
        height: 20,
        lineThickness: 1,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _addLine() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.line,
        x: 5,
        y: 20,
        width: widget.template.widthMm - 10,
        height: 1,
        lineThickness: 1,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _addDateTime() {
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.dateTime,
        x: 5,
        y: 5,
        width: 50,
        height: 10,
        text: 'dd/MM/yyyy',
        fontSize: 24,
        rotation: 0,
        dateTimeFormat: 'dd/MM/yyyy',
      ));
      _selectedId = _elements.last.id;
    });
  }

  Future<void> _addImage() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.gallery);
    if (xfile == null) return;
    final bytes = await xfile.readAsBytes();
    setState(() {
      _elements.add(LabelElement(
        id: _uuid.v4(),
        type: ElementType.image,
        x: 5,
        y: 5,
        width: 30,
        height: 30,
        imageBytes: bytes,
        rotation: 0,
      ));
      _selectedId = _elements.last.id;
    });
  }

  void _deleteSelected() {
    if (_selectedId == null) return;
    setState(() {
      _elements.removeWhere((e) => e.id == _selectedId);
      _selectedId = null;
    });
  }

  void _duplicateSelected() {
    if (_selected == null) return;
    final clone = _selected!.copyWith(
      id: _uuid.v4(),
      x: _selected!.x + 5,
      y: _selected!.y + 5,
    );
    setState(() {
      _elements.add(clone);
      _selectedId = clone.id;
    });
  }

  void _bringForward() {
    if (_selectedId == null) return;
    final idx = _elements.indexWhere((e) => e.id == _selectedId);
    if (idx < _elements.length - 1) {
      setState(() {
        final el = _elements.removeAt(idx);
        _elements.insert(idx + 1, el);
      });
    }
  }

  void _sendBackward() {
    if (_selectedId == null) return;
    final idx = _elements.indexWhere((e) => e.id == _selectedId);
    if (idx > 0) {
      setState(() {
        final el = _elements.removeAt(idx);
        _elements.insert(idx - 1, el);
      });
    }
  }

  void _updateSelected(LabelElement updated) {
    setState(() {
      final idx = _elements.indexWhere((e) => e.id == updated.id);
      if (idx >= 0) _elements[idx] = updated;
    });
  }

  void _goToPreview() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrintPreviewScreen(
          template: widget.template,
          elements: List.from(_elements),
          mediaType: widget.mediaType,
          gapMm: widget.gapMm,
          printerConfig: widget.printerConfig,
          wifiService: widget.wifiService,
          usbService: widget.usbService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0D0D),
        foregroundColor: Colors.white,
        title: Text(
          'EDITOR DE ETIQUETA',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 20,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        actions: [
          if (_selectedId != null) ...[
            IconButton(
              icon: const Icon(Icons.copy, size: 20),
              tooltip: 'Duplicar',
              onPressed: _duplicateSelected,
            ),
            IconButton(
              icon: const Icon(Icons.arrow_upward, size: 20),
              tooltip: 'Al frente',
              onPressed: _bringForward,
            ),
            IconButton(
              icon: const Icon(Icons.arrow_downward, size: 20),
              tooltip: 'Atrás',
              onPressed: _sendBackward,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFE00000)),
              tooltip: 'Eliminar',
              onPressed: _deleteSelected,
            ),
            const SizedBox(width: 4),
          ],
          TextButton.icon(
            onPressed: _elements.isEmpty ? null : _goToPreview,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: Text(
              'VISTA PREVIA',
              style: TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 15,
                letterSpacing: 1.5,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFE00000),
              disabledForegroundColor: Colors.white24,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // ── Toolbar ──
          _buildToolbar(theme),
          // ── Canvas area ──
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedId = null),
              child: Container(
                color: const Color(0xFF1A1A1A),
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: _buildCanvas(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ── Properties panel ──
          if (_selected != null) _buildPropertiesPanel(theme),
        ],
      ),
    );
  }

  Widget _buildToolbar(ThemeData theme) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF181818),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.07)),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        children: [
          _toolBtn(Icons.text_fields, 'Texto', _addText),
          const SizedBox(width: 4),
          _toolBtn(Icons.qr_code_2, 'QR', _addQr),
          const SizedBox(width: 4),
          _toolBtn(Icons.barcode_reader, 'Código de barras', _addBarcode),
          const SizedBox(width: 4),
          _toolBtn(Icons.image_outlined, 'Imagen', _addImage),
          const SizedBox(width: 4),
          _toolBtn(Icons.crop_square_outlined, 'Rectángulo', _addRectangle),
          const SizedBox(width: 4),
          _toolBtn(Icons.horizontal_rule, 'Línea', _addLine),
          const SizedBox(width: 4),
          _toolBtn(Icons.calendar_today_outlined, 'Fecha/Hora', _addDateTime),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, String label, VoidCallback onTap) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white70, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvas() {
    final w = _canvasWidthPx;
    final h = _canvasHeightPx;

    return Stack(
      children: [
        // Label background (white)
        Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 16,
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Grid guide
              CustomPaint(
                size: Size(w, h),
                painter: _GridPainter(mmToPx: _mmToPx),
              ),
              // Elements
              ..._elements.map((el) => _buildElementWidget(el)),
            ],
          ),
        ),
        // Size label overlay
        Positioned(
          bottom: -20,
          left: 0,
          child: Text(
            '${widget.template.widthMm.toStringAsFixed(0)} × ${widget.template.heightMm.toStringAsFixed(0)} mm',
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 11,
              fontFamily: 'Sansation',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildElementWidget(LabelElement el) {
    final isSelected = el.id == _selectedId;
    final left = el.x * _mmToPx;
    final top = el.y * _mmToPx;
    final width = max(el.width * _mmToPx, 10.0);
    final height = max(el.height * _mmToPx, 10.0);

    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedId = el.id);
        },
        onPanStart: (d) {
          setState(() => _selectedId = el.id);
          _dragStart = d.globalPosition;
          _elementStartPos = Offset(el.x, el.y);
          _isResizing = false;
        },
        onPanUpdate: (d) {
          if (_isResizing) return;
          final delta = d.globalPosition - _dragStart;
          final newX = (_elementStartPos.dx + delta.dx / _mmToPx)
              .clamp(0.0, widget.template.widthMm - el.width);
          final newY = (_elementStartPos.dy + delta.dy / _mmToPx)
              .clamp(0.0, widget.template.heightMm - el.height);
          _updateSelected(el.copyWith(x: newX, y: newY));
        },
        child: SizedBox(
          width: width + (isSelected ? 16 : 0),
          height: height + (isSelected ? 16 : 0),
          child: Stack(
            children: [
              Positioned(
                left: isSelected ? 8 : 0,
                top: isSelected ? 8 : 0,
                child: Container(
                  width: width,
                  height: height,
                  decoration: isSelected
                      ? BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFFE00000),
                            width: 1.5,
                          ),
                        )
                      : null,
                  child: ClipRect(child: _renderElement(el, width, height)),
                ),
              ),
              // Resize handle
              if (isSelected)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onPanStart: (d) {
                      _isResizing = true;
                      _resizeStart = d.globalPosition;
                      _startW = el.width;
                      _startH = el.height;
                    },
                    onPanUpdate: (d) {
                      final delta = d.globalPosition - _resizeStart;
                      final newW = max(5.0, _startW + delta.dx / _mmToPx);
                      final newH = max(5.0, _startH + delta.dy / _mmToPx);
                      _updateSelected(el.copyWith(width: newW, height: newH));
                    },
                    onPanEnd: (_) => _isResizing = false,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE00000),
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(3),
                        ),
                      ),
                      child: const Icon(
                        Icons.open_in_full,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _renderElement(LabelElement el, double w, double h) {
    switch (el.type) {
      case ElementType.text:
      case ElementType.dateTime:
        final displayText = el.type == ElementType.dateTime
            ? _formatDateTime(el.dateTimeFormat ?? 'dd/MM/yyyy')
            : (el.text ?? '');
        final fs = (el.fontSize ?? 24) * _mmToPx / 25.4 * 2.5;
        return Container(
          color: Colors.transparent,
          alignment: Alignment.topLeft,
          padding: const EdgeInsets.all(1),
          child: Text(
            displayText,
            style: TextStyle(
              fontFamily: 'Sansation',
              fontSize: fs.clamp(8.0, 60.0),
              fontWeight: (el.fontBold ?? false) ? FontWeight.bold : FontWeight.normal,
              fontStyle: (el.fontItalic ?? false) ? FontStyle.italic : FontStyle.normal,
              color: Colors.black,
              height: 1.1,
            ),
            overflow: TextOverflow.clip,
          ),
        );

      case ElementType.barcode:
        return Container(
          color: Colors.white,
          child: Column(
            children: [
              Expanded(
                child: CustomPaint(
                  size: Size(w, h * 0.75),
                  painter: _SimpleBarcodePainter(text: el.text ?? '123456'),
                ),
              ),
              if (el.showHumanReadable == true)
                Text(
                  el.text ?? '123456',
                  style: const TextStyle(fontSize: 7, color: Colors.black),
                  overflow: TextOverflow.clip,
                ),
            ],
          ),
        );

      case ElementType.qrCode:
        return Container(
          color: Colors.white,
          child: CustomPaint(
            size: Size(w, h),
            painter: _QrPlaceholderPainter(),
          ),
        );

      case ElementType.rectangle:
        return Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.black,
              width: (el.lineThickness ?? 1).toDouble().clamp(1.0, 5.0),
            ),
          ),
        );

      case ElementType.line:
        return Container(
          height: (el.lineThickness ?? 1).toDouble().clamp(1.0, 5.0),
          color: Colors.black,
        );

      case ElementType.image:
        if (el.imageBytes != null) {
          return Image.memory(
            el.imageBytes!,
            fit: BoxFit.contain,
          );
        }
        return const Center(
          child: Icon(Icons.image_not_supported, color: Colors.grey),
        );
    }
  }

  String _formatDateTime(String format) {
    final now = DateTime.now();
    return format
        .replaceAll('dd', now.day.toString().padLeft(2, '0'))
        .replaceAll('MM', now.month.toString().padLeft(2, '0'))
        .replaceAll('yyyy', now.year.toString())
        .replaceAll('HH', now.hour.toString().padLeft(2, '0'))
        .replaceAll('mm', now.minute.toString().padLeft(2, '0'));
  }

  Widget _buildPropertiesPanel(ThemeData theme) {
    final el = _selected!;
    return Container(
      constraints: const BoxConstraints(maxHeight: 240),
      decoration: BoxDecoration(
        color: const Color(0xFF181818),
        border: Border(
          top: BorderSide(color: const Color(0xFFE00000).withOpacity(0.4)),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Panel title
            Row(
              children: [
                Text(
                  _elementTypeLabel(el.type),
                  style: const TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 15,
                    letterSpacing: 2,
                    color: Color(0xFFE00000),
                  ),
                ),
                const Spacer(),
                Text(
                  'PROPIEDADES',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 13,
                    letterSpacing: 2,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Position & size row
            Row(
              children: [
                _propField(
                  label: 'X (mm)',
                  value: el.x.toStringAsFixed(1),
                  onChanged: (v) {
                    final d = double.tryParse(v);
                    if (d != null) _updateSelected(el.copyWith(x: d));
                  },
                ),
                const SizedBox(width: 8),
                _propField(
                  label: 'Y (mm)',
                  value: el.y.toStringAsFixed(1),
                  onChanged: (v) {
                    final d = double.tryParse(v);
                    if (d != null) _updateSelected(el.copyWith(y: d));
                  },
                ),
                const SizedBox(width: 8),
                _propField(
                  label: 'Ancho',
                  value: el.width.toStringAsFixed(1),
                  onChanged: (v) {
                    final d = double.tryParse(v);
                    if (d != null) _updateSelected(el.copyWith(width: d));
                  },
                ),
                const SizedBox(width: 8),
                _propField(
                  label: 'Alto',
                  value: el.height.toStringAsFixed(1),
                  onChanged: (v) {
                    final d = double.tryParse(v);
                    if (d != null) _updateSelected(el.copyWith(height: d));
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Type-specific fields
            if (el.type == ElementType.text || el.type == ElementType.dateTime)
              _buildTextProps(el),
            if (el.type == ElementType.barcode) _buildBarcodeProps(el),
            if (el.type == ElementType.qrCode) _buildQrProps(el),
            if (el.type == ElementType.rectangle || el.type == ElementType.line)
              _buildShapeProps(el),
          ],
        ),
      ),
    );
  }

  Widget _buildTextProps(LabelElement el) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _propFieldFull(
                label: el.type == ElementType.dateTime ? 'Formato' : 'Texto',
                value: el.text ?? '',
                onChanged: (v) => _updateSelected(el.copyWith(text: v)),
              ),
            ),
            const SizedBox(width: 8),
            _propField(
              label: 'Tamaño',
              value: (el.fontSize ?? 24).toString(),
              onChanged: (v) {
                final d = int.tryParse(v);
                if (d != null) _updateSelected(el.copyWith(fontSize: d.toDouble()));
              },
            ),
            const SizedBox(width: 8),
            // Bold toggle
            _toggleChip(
              label: 'B',
              active: el.fontBold ?? false,
              onTap: () => _updateSelected(el.copyWith(fontBold: !(el.fontBold ?? false))),
              bold: true,
            ),
            const SizedBox(width: 4),
            // Italic toggle
            _toggleChip(
              label: 'I',
              active: el.fontItalic ?? false,
              onTap: () => _updateSelected(el.copyWith(fontItalic: !(el.fontItalic ?? false))),
              italic: true,
            ),
          ],
        ),
        if (el.type == ElementType.dateTime)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Formatos: dd/MM/yyyy · yyyy-MM-dd · HH:mm · dd/MM/yyyy HH:mm',
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 11,
                color: Colors.white38,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBarcodeProps(LabelElement el) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _propFieldFull(
            label: 'Contenido',
            value: el.text ?? '',
            onChanged: (v) => _updateSelected(el.copyWith(text: v)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tipo',
                  style: TextStyle(
                      fontFamily: 'Sansation',
                      fontSize: 11,
                      color: Colors.white54)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DropdownButton<BarcodeType>(
                  value: el.barcodeType ?? BarcodeType.code128,
                  dropdownColor: const Color(0xFF222222),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12, fontFamily: 'Sansation'),
                  underline: const SizedBox(),
                  isExpanded: true,
                  items: BarcodeType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.name.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (t) {
                    if (t != null) _updateSelected(el.copyWith(barcodeType: t));
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _toggleChip(
          label: 'HRI',
          active: el.showHumanReadable ?? true,
          onTap: () => _updateSelected(
              el.copyWith(showHumanReadable: !(el.showHumanReadable ?? true))),
        ),
      ],
    );
  }

  Widget _buildQrProps(LabelElement el) {
    return _propFieldFull(
      label: 'URL / Contenido',
      value: el.text ?? '',
      onChanged: (v) => _updateSelected(el.copyWith(text: v)),
    );
  }

  Widget _buildShapeProps(LabelElement el) {
    return Row(
      children: [
        _propField(
          label: 'Grosor (px)',
          value: (el.lineThickness ?? 1).toString(),
          onChanged: (v) {
            final d = int.tryParse(v);
            if (d != null) _updateSelected(el.copyWith(lineThickness: d.toDouble()));
          },
        ),
      ],
    );
  }

  Widget _propField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return SizedBox(
      width: 72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Sansation', fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 4),
          TextFormField(
            initialValue: value,
            style: const TextStyle(
                color: Colors.white, fontSize: 13, fontFamily: 'Sansation'),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              filled: true,
              fillColor: Colors.white.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
            ),
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true, signed: false),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _propFieldFull({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontFamily: 'Sansation', fontSize: 11, color: Colors.white54)),
        const SizedBox(height: 4),
        TextFormField(
          initialValue: value,
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontFamily: 'Sansation'),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            filled: true,
            fillColor: Colors.white.withOpacity(0.07),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _toggleChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
    bool bold = false,
    bool italic = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE00000) : Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              fontFamily: 'Sansation',
            ),
          ),
        ),
      ),
    );
  }

  String _elementTypeLabel(ElementType type) {
    switch (type) {
      case ElementType.text:
        return 'TEXTO';
      case ElementType.barcode:
        return 'CÓDIGO DE BARRAS';
      case ElementType.qrCode:
        return 'CÓDIGO QR';
      case ElementType.image:
        return 'IMAGEN';
      case ElementType.rectangle:
        return 'RECTÁNGULO';
      case ElementType.line:
        return 'LÍNEA';
      case ElementType.dateTime:
        return 'FECHA / HORA';
    }
  }
}

// ── Custom Painters ──────────────────────────────────────────────────────────

class _GridPainter extends CustomPainter {
  final double mmToPx;
  _GridPainter({required this.mmToPx});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.12)
      ..strokeWidth = 0.5;
    // Every 5mm
    final step = 5 * mmToPx;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

class _SimpleBarcodePainter extends CustomPainter {
  final String text;
  _SimpleBarcodePainter({required this.text});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    final random = Random(text.hashCode);
    double x = 2;
    while (x < size.width - 2) {
      final barW = random.nextDouble() * 3 + 1;
      if (random.nextBool()) {
        canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
      }
      x += barW + 1;
    }
  }

  @override
  bool shouldRepaint(_SimpleBarcodePainter old) => old.text != text;
}

class _QrPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    final cellSize = size.width / 10;

    // Rough QR pattern placeholder
    final pattern = [
      [1,1,1,1,1,1,1,0,0,0],
      [1,0,0,0,0,0,1,0,1,0],
      [1,0,1,1,1,0,1,0,0,1],
      [1,0,1,1,1,0,1,0,1,0],
      [1,0,0,0,0,0,1,0,0,1],
      [1,1,1,1,1,1,1,0,1,0],
      [0,0,0,0,0,0,0,0,0,1],
      [0,1,0,1,0,1,0,1,0,0],
      [0,0,1,0,1,0,1,0,1,0],
      [0,1,0,0,1,0,0,1,0,1],
    ];

    for (int r = 0; r < pattern.length; r++) {
      for (int c = 0; c < pattern[r].length; c++) {
        if (pattern[r][c] == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cellSize, r * cellSize, cellSize, cellSize),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPlaceholderPainter old) => false;
}
