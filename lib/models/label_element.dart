import 'dart:typed_data';
import 'dart:ui';

enum ElementType { text, barcode, qrCode, image, rectangle, line, dateTime }

enum BarcodeType {
  code128,
  code39,
  ean13,
  ean8,
  upca,
  upce,
  itf14,
  dataMatrix,
}

/// A single element placed on a label (text, barcode, QR, shape, image...).
class LabelElement {
  String id;
  ElementType type;
  double x; // mm from left
  double y; // mm from top
  double width;
  double height;
  double rotation; // degrees
  bool isSelected;

  // Text / barcode / QR / date-time payload
  String? text;
  String? fontFamily;
  double? fontSize;
  bool? fontBold;
  bool? fontItalic;
  Color? textColor;
  Color? backgroundColor;

  // Barcode specifics
  BarcodeType? barcodeType;
  bool? showHumanReadable;
  double? barcodeHeight;

  // QR specifics
  double? qrSize;

  // Date/time specifics
  String? dateTimeFormat;

  // Image specifics
  String? imagePath;
  Uint8List? imageBytes;

  // Shape specifics (rectangle / line)
  Color? strokeColor;
  double? lineThickness;
  bool? filled;

  LabelElement({
    required this.id,
    required this.type,
    this.x = 0,
    this.y = 0,
    this.width = 30,
    this.height = 10,
    this.rotation = 0,
    this.isSelected = false,
    this.text,
    this.fontFamily = 'Sansation',
    this.fontSize,
    this.fontBold,
    this.fontItalic,
    this.textColor = const Color(0xFF000000),
    this.backgroundColor = const Color(0x00000000),
    this.barcodeType,
    this.showHumanReadable,
    this.barcodeHeight,
    this.qrSize,
    this.dateTimeFormat,
    this.imagePath,
    this.imageBytes,
    this.strokeColor = const Color(0xFF000000),
    this.lineThickness,
    this.filled = false,
  });

  // ── Backwards-compatible aliases (other names used across the app) ──────
  String get content => text ?? '';
  bool get bold => fontBold ?? false;
  bool get italic => fontItalic ?? false;
  double get strokeWidth => lineThickness ?? 1.0;
  double get lineWidth => lineThickness ?? 1.0;
  double get xMm => x;
  double get yMm => y;
  double get widthMm => width;
  double get heightMm => height;

  LabelElement copyWith({
    String? id,
    ElementType? type,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    bool? isSelected,
    String? text,
    String? fontFamily,
    double? fontSize,
    bool? fontBold,
    bool? fontItalic,
    Color? textColor,
    Color? backgroundColor,
    BarcodeType? barcodeType,
    bool? showHumanReadable,
    double? barcodeHeight,
    double? qrSize,
    String? dateTimeFormat,
    String? imagePath,
    Uint8List? imageBytes,
    Color? strokeColor,
    double? lineThickness,
    bool? filled,
  }) {
    return LabelElement(
      id: id ?? this.id,
      type: type ?? this.type,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      isSelected: isSelected ?? this.isSelected,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      fontBold: fontBold ?? this.fontBold,
      fontItalic: fontItalic ?? this.fontItalic,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      barcodeType: barcodeType ?? this.barcodeType,
      showHumanReadable: showHumanReadable ?? this.showHumanReadable,
      barcodeHeight: barcodeHeight ?? this.barcodeHeight,
      qrSize: qrSize ?? this.qrSize,
      dateTimeFormat: dateTimeFormat ?? this.dateTimeFormat,
      imagePath: imagePath ?? this.imagePath,
      imageBytes: imageBytes ?? this.imageBytes,
      strokeColor: strokeColor ?? this.strokeColor,
      lineThickness: lineThickness ?? this.lineThickness,
      filled: filled ?? this.filled,
    );
  }
}
