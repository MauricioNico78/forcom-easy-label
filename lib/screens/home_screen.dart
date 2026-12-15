import 'package:flutter/material.dart';
import '../models/printer_config.dart';
import '../services/wifi_printer_service.dart';
import '../services/usb_printer_service.dart';
import 'printer_config_screen.dart';
import 'template_selector_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final WifiPrinterService _wifiService = WifiPrinterService();
  final UsbPrinterService _usbService = UsbPrinterService();

  PrinterConfig? _currentPrinter;
  bool _isConnecting = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  bool get _isConnected {
    if (_currentPrinter == null) return false;
    if (_currentPrinter!.connectionType == ConnectionType.wifi) {
      return _wifiService.isConnected;
    }
    return _usbService.isConnected;
  }

  Future<void> _connectPrinter() async {
    if (_currentPrinter == null) {
      _navigateToPrinterConfig();
      return;
    }

    setState(() => _isConnecting = true);

    try {
      bool success = false;
      if (_currentPrinter!.connectionType == ConnectionType.wifi) {
        success = await _wifiService.connect(
          _currentPrinter!.ipAddress,
          _currentPrinter!.port,
        );
      } else {
        // USB: handled in printer config screen
        success = _usbService.isConnected;
      }

      if (mounted) {
        setState(() {});
        _showSnackBar(
          success ? 'Impresora conectada correctamente' : 'No se pudo conectar a la impresora',
          success ? Colors.green : Colors.red,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: ${e.toString()}', Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _disconnectPrinter() async {
    if (_currentPrinter?.connectionType == ConnectionType.wifi) {
      await _wifiService.disconnect();
    } else {
      await _usbService.disconnect();
    }
    setState(() {});
    _showSnackBar('Impresora desconectada', Colors.orange);
  }

  void _navigateToPrinterConfig() async {
    final result = await Navigator.push<PrinterConfig>(
      context,
      MaterialPageRoute(
        builder: (ctx) => PrinterConfigScreen(
          currentConfig: _currentPrinter,
          wifiService: _wifiService,
          usbService: _usbService,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _currentPrinter = result);
    }
  }

  void _navigateToNewLabel() {
    if (!_isConnected) {
      _showSnackBar('Conectá la impresora antes de crear una etiqueta', Colors.orange);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => TemplateSelectorScreen(
          wifiService: _wifiService,
          usbService: _usbService,
          currentPrinter: _currentPrinter!,
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Sansation')),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EASY LABEL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Configurar impresora',
            onPressed: _navigateToPrinterConfig,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLogoSection(),
              const SizedBox(height: 28),
              _buildPrinterStatusCard(),
              const SizedBox(height: 20),
              _buildQuickActions(),
              const SizedBox(height: 20),
              _buildInfoSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Image.asset(
            'assets/images/logo_horizontal.png',
            height: 48,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 10),
          Text(
            'EASY LABEL',
            style: TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 32,
              letterSpacing: 3,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(
            'Sistema de impresión de etiquetas',
            style: TextStyle(
              fontFamily: 'Sansation',
              fontSize: 13,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrinterStatusCard() {
    final theme = Theme.of(context);
    final connected = _isConnected;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'IMPRESORA',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 16,
                    letterSpacing: 2,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (ctx, child) {
                    return Transform.scale(
                      scale: connected ? _pulseAnimation.value : 1.0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: connected ? Colors.green : Colors.grey.shade700,
                          boxShadow: connected
                              ? [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 8, spreadRadius: 2)]
                              : null,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  connected ? 'CONECTADA' : 'DESCONECTADA',
                  style: TextStyle(
                    fontFamily: 'Sansation',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: connected ? Colors.green : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_currentPrinter != null) ...[
              _buildPrinterDetail(
                Icons.print_outlined,
                _currentPrinter!.name,
              ),
              const SizedBox(height: 8),
              _buildPrinterDetail(
                _currentPrinter!.connectionType == ConnectionType.wifi
                    ? Icons.wifi
                    : Icons.usb,
                _currentPrinter!.connectionType == ConnectionType.wifi
                    ? '${_currentPrinter!.ipAddress}:${_currentPrinter!.port}'
                    : 'Conexión USB',
              ),
            ] else ...[
              Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.white.withOpacity(0.4)),
                  const SizedBox(width: 8),
                  Text(
                    'Ninguna impresora configurada',
                    style: TextStyle(
                      fontFamily: 'Sansation',
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _isConnecting
                      ? ElevatedButton(
                          onPressed: null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              const Text('Conectando...'),
                            ],
                          ),
                        )
                      : connected
                          ? OutlinedButton.icon(
                              onPressed: _disconnectPrinter,
                              icon: const Icon(Icons.link_off, size: 18),
                              label: const Text('Desconectar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange,
                                side: const BorderSide(color: Colors.orange),
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: _connectPrinter,
                              icon: const Icon(Icons.link, size: 18),
                              label: Text(_currentPrinter == null ? 'Configurar impresora' : 'Conectar'),
                            ),
                ),
                if (_currentPrinter != null) ...[
                  const SizedBox(width: 10),
                  IconButton(
                    onPressed: _navigateToPrinterConfig,
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Editar configuración',
                    style: IconButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrinterDetail(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Sansation',
              fontSize: 14,
              color: Colors.white,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ACCIONES',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 16,
            letterSpacing: 2,
            color: Colors.white.withOpacity(0.5),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_box_outlined,
                label: 'Nueva\netiqueta',
                onTap: _navigateToNewLabel,
                enabled: _isConnected,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.print_outlined,
                label: 'Imprimir\nde nuevo',
                onTap: _isConnected ? () => _showSnackBar('Sin historial reciente', Colors.grey) : null,
                enabled: _isConnected,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.wifi_find_outlined,
                label: 'Buscar\nimpresoras',
                onTap: _navigateToPrinterConfig,
                enabled: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'INFORMACIÓN',
              style: TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 16,
                letterSpacing: 2,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 12),
            _InfoRow(icon: Icons.check_circle_outline, text: 'Compatible con impresoras EASY LABEL Wifi'),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.check_circle_outline, text: 'Conexión WiFi y USB'),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.check_circle_outline, text: 'Vista previa antes de imprimir'),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.check_circle_outline, text: 'Múltiples formatos de etiqueta'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'v1.0.0 · FORCOM',
                  style: TextStyle(
                    fontFamily: 'Sansation',
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.3),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = enabled ? theme.colorScheme.primary : Colors.grey.shade700;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled ? color.withOpacity(0.3) : Colors.grey.shade800,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 12,
                color: enabled ? Colors.white : Colors.grey.shade600,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Sansation',
              fontSize: 13,
              color: Colors.white70,
            ),
          ),
        ),
      ],
    );
  }
}
