import 'package:flutter/material.dart';
import '../models/label_template.dart';
import '../models/printer_config.dart';
import '../services/wifi_printer_service.dart';
import '../services/usb_printer_service.dart';
import 'label_editor_screen.dart';

class TemplateSelectorScreen extends StatefulWidget {
  final PrinterConfig currentPrinter;
  final WifiPrinterService wifiService;
  final UsbPrinterService usbService;

  const TemplateSelectorScreen({
    super.key,
    required this.currentPrinter,
    required this.wifiService,
    required this.usbService,
  });

  @override
  State<TemplateSelectorScreen> createState() => _TemplateSelectorScreenState();
}

class _TemplateSelectorScreenState extends State<TemplateSelectorScreen> {
  LabelTemplate? _selectedTemplate;
  final _customWidthCtrl = TextEditingController(text: '100');
  final _customHeightCtrl = TextEditingController(text: '50');
  String _mediaType = 'direct'; // direct or ribbon
  int _gap = 2; // mm

  @override
  void dispose() {
    _customWidthCtrl.dispose();
    _customHeightCtrl.dispose();
    super.dispose();
  }

  LabelTemplate get _effectiveTemplate {
    if (_selectedTemplate?.isCustom == true) {
      final w = double.tryParse(_customWidthCtrl.text) ?? 100;
      final h = double.tryParse(_customHeightCtrl.text) ?? 50;
      return LabelTemplate.custom(widthMm: w, heightMm: h);
    }
    return _selectedTemplate ?? LabelTemplate.presets.first;
  }

  void _proceed() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LabelEditorScreen(
          template: _effectiveTemplate,
          mediaType: _mediaType,
          gapMm: _gap,
          printerConfig: widget.currentPrinter,
          wifiService: widget.wifiService,
          usbService: widget.usbService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presets = LabelTemplate.presets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TIPO DE ETIQUETA'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSectionLabel('TAMAÑO DE ETIQUETA'),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.5,
                    ),
                    itemCount: presets.length,
                    itemBuilder: (ctx, i) {
                      final tpl = presets[i];
                      final isSelected = _selectedTemplate?.name == tpl.name;
                      return _buildTemplateCard(tpl, isSelected, theme);
                    },
                  ),
                  if (_selectedTemplate?.isCustom == true) ...[
                    const SizedBox(height: 20),
                    _buildCustomSizeSection(theme),
                  ],
                  const SizedBox(height: 24),
                  _buildSectionLabel('TIPO DE IMPRESIÓN'),
                  const SizedBox(height: 10),
                  _buildMediaTypeSelector(theme),
                  const SizedBox(height: 24),
                  _buildSectionLabel('SEPARACIÓN ENTRE ETIQUETAS'),
                  const SizedBox(height: 10),
                  _buildGapSelector(theme),
                  const SizedBox(height: 20),
                  _buildPreviewSection(theme),
                ],
              ),
            ),
          ),
          _buildBottomBar(theme),
        ],
      ),
    );
  }

  Widget _buildTemplateCard(LabelTemplate tpl, bool isSelected, ThemeData theme) {
    return GestureDetector(
      onTap: () => setState(() => _selectedTemplate = tpl),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.12)
              : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : Colors.white12,
            width: isSelected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLabelVisual(tpl, isSelected, theme),
            const SizedBox(height: 8),
            Text(
              tpl.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sansation',
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? theme.colorScheme.primary : Colors.white,
              ),
            ),
            if (!tpl.isCustom)
              Text(
                '${tpl.widthMm.toInt()}×${tpl.heightMm.toInt()} mm',
                style: TextStyle(
                  fontFamily: 'Sansation',
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.5),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelVisual(LabelTemplate tpl, bool isSelected, ThemeData theme) {
    if (tpl.isCustom) {
      return Icon(
        Icons.tune,
        size: 28,
        color: isSelected ? theme.colorScheme.primary : Colors.white38,
      );
    }

    final maxW = 50.0;
    final maxH = 32.0;
    final ratio = tpl.widthMm / tpl.heightMm;
    double w, h;
    if (ratio > maxW / maxH) {
      w = maxW;
      h = maxW / ratio;
    } else {
      h = maxH;
      w = maxH * ratio;
    }

    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(
          color: isSelected ? theme.colorScheme.primary : Colors.white30,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        child: Container(
          width: w * 0.6,
          height: 2,
          color: (isSelected ? theme.colorScheme.primary : Colors.white30)
              .withOpacity(0.4),
        ),
      ),
    );
  }

  Widget _buildCustomSizeSection(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DIMENSIONES PERSONALIZADAS',
            style: TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 14,
              letterSpacing: 2,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customWidthCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ancho (mm)',
                    suffixText: 'mm',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              const Text('×', style: TextStyle(color: Colors.white54, fontSize: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _customHeightCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Alto (mm)',
                    suffixText: 'mm',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaTypeSelector(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _buildChoiceChip(
            label: 'Térmica directa',
            icon: Icons.thermostat_outlined,
            subtitle: 'Papel térmico s/ribbon',
            selected: _mediaType == 'direct',
            onTap: () => setState(() => _mediaType = 'direct'),
            theme: theme,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildChoiceChip(
            label: 'Transferencia',
            icon: Icons.loop,
            subtitle: 'Ribbon + etiqueta',
            selected: _mediaType == 'ribbon',
            onTap: () => setState(() => _mediaType = 'ribbon'),
            theme: theme,
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required IconData icon,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withOpacity(0.12)
              : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : Colors.white12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 24,
                color: selected ? theme.colorScheme.primary : Colors.white38),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sansation',
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: selected ? theme.colorScheme.primary : Colors.white,
              ),
            ),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 10,
                color: Colors.white.withOpacity(0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGapSelector(ThemeData theme) {
    return Row(
      children: [
        for (final g in [2, 3, 4, 6])
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _gap = g),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: EdgeInsets.only(right: g == 6 ? 0 : 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _gap == g
                      ? theme.colorScheme.primary.withOpacity(0.12)
                      : const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _gap == g ? theme.colorScheme.primary : Colors.white12,
                    width: _gap == g ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '$g',
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 20,
                        color: _gap == g
                            ? theme.colorScheme.primary
                            : Colors.white,
                      ),
                    ),
                    Text(
                      'mm',
                      style: TextStyle(
                        fontFamily: 'Sansation',
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPreviewSection(ThemeData theme) {
    if (_selectedTemplate == null) return const SizedBox.shrink();

    final tpl = _effectiveTemplate;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RESUMEN',
            style: TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 14,
              letterSpacing: 2,
              color: Colors.white.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('Tamaño', '${tpl.widthMm.toStringAsFixed(0)}×${tpl.heightMm.toStringAsFixed(0)} mm '
              '(${tpl.widthDots}×${tpl.heightDots} pts)'),
          _infoRow('Impresión', _mediaType == 'direct' ? 'Térmica directa' : 'Transferencia térmica'),
          _infoRow('Separación', '$_gap mm entre etiquetas'),
          _infoRow('Impresora', widget.currentPrinter.name),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 12,
                color: Colors.white.withOpacity(0.4),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Sansation',
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ThemeData theme) {
    final canProceed = _selectedTemplate != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D0D),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: ElevatedButton.icon(
        onPressed: canProceed ? _proceed : null,
        icon: const Icon(Icons.edit_outlined, size: 20),
        label: const Text('DISEÑAR ETIQUETA'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          textStyle: const TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 18,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'BebasNeue',
        fontSize: 15,
        letterSpacing: 2,
        color: Colors.white.withOpacity(0.5),
      ),
    );
  }
}
