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

class LabelElement {
  String id;
  ElementType type;
  double x; // mm from left
  double y; // mm from top
  double width;
  double height;
  double rotation; // degrees
  bool isSelected;

  // Text / Barcode / QR data
  String content;
  String fontFamily;
  double fontSize;
  bool bold;
  bool italic;
  Color textColor;
  Color backgroundColor;

  // Barcode specifics
  BarcodeType barcodeType;
  bool showHumanReadable;

  // Image specifics
  String? imagePath;

  // Shape specifics
  Color strokeColor;
  double strokeWidth;
  bool filled;

  LabelElement({
    required this.id,
    required this.type,
    this.x = 0,
    this.y = 0,
    this.width = 30,
    this.height = 10,
    this.rotation = 0,
    this.isSelected = false,
    this.content = '',
    this.fontFamily = 'Sansation',
    this.fontSize = 12,
    this.bold = false,
    this.italic = false,
    this.textColor = const Color(0xFF000000),
    this.backgroundColor = const Color(0x00000000),
    this.barcodeType = BarcodeType.code128,
    this.showHumanReadable = true,
    this.imagePath,
    this.strokeColor = const Color(0xFF000000),
    this.strokeWidth = 1.0,
    this.filled = false,
  });

  LabelElement copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    bool? isSelected,
    String? content,
    double? fontSize,
    bool? bold,
    bool? italic,
  }) {
    return LabelElement(
      id: id,
      type: type,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      isSelected: isSelected ?? this.isSelected,
      content: content ?? this.content,
      fontFamily: fontFamily,
      fontSize: fontSize ?? this.fontSize,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      textColor: textColor,
      backgroundColor: backgroundColor,
      barcodeType: barcodeType,
      showHumanReadable: showHumanReadable,
      imagePath: imagePath,
      strokeColor: strokeColor,
      strokeWidth: strokeWidth,
      filled: filled,
    );
  }
}
