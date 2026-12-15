class LabelTemplate {
  final String id;
  final String name;
  final double widthMm;
  final double heightMm;
  final String? description;

  const LabelTemplate({
    required this.id,
    required this.name,
    required this.widthMm,
    required this.heightMm,
    this.description,
  });

  /// A custom, free-size template (not one of the fixed presets).
  factory LabelTemplate.custom({
    required double widthMm,
    required double heightMm,
  }) {
    return LabelTemplate(
      id: 'custom',
      name: 'Personalizada',
      widthMm: widthMm,
      heightMm: heightMm,
      description: 'Tamaño libre',
    );
  }

  bool get isCustom => id == 'custom';

  // dpi base 203
  int get widthDots => (widthMm * 8).round();
  int get heightDots => (heightMm * 8).round();

  static const List<LabelTemplate> presets = [
    LabelTemplate(
      id: '55x44',
      name: '55 × 44 mm',
      widthMm: 55,
      heightMm: 44,
      description: 'Etiqueta producto estándar',
    ),
    LabelTemplate(
      id: '55x25',
      name: '55 × 25 mm',
      widthMm: 55,
      heightMm: 25,
      description: 'Etiqueta precio pequeña',
    ),
    LabelTemplate(
      id: '100x100',
      name: '100 × 100 mm',
      widthMm: 100,
      heightMm: 100,
      description: 'Etiqueta cuadrada grande',
    ),
    LabelTemplate(
      id: '100x160',
      name: '100 × 160 mm',
      widthMm: 100,
      heightMm: 160,
      description: 'Etiqueta grande / logística',
    ),
    LabelTemplate(
      id: 'mercadolibre',
      name: 'Mercado Libre',
      widthMm: 100,
      heightMm: 150,
      description: 'Envíos Mercado Libre (100×150 mm)',
    ),
    LabelTemplate(
      id: 'custom',
      name: 'Personalizada',
      widthMm: 100,
      heightMm: 100,
      description: 'Tamaño libre',
    ),
  ];
}
