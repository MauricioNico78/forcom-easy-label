import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/printer_config.dart';
import '../services/wifi_printer_service.dart';
import '../services/usb_printer_service.dart';
import 'package:usb_serial/usb_serial.dart';

class PrinterConfigScreen extends StatefulWidget {
  final PrinterConfig? currentConfig;
  final WifiPrinterService wifiService;
  final UsbPrinterService usbService;

  const PrinterConfigScreen({
    super.key,
    this.currentConfig,
    required this.wifiService,
    required this.usbService,
  });

  @override
  State<PrinterConfigScreen> createState() => _PrinterConfigScreenState();
}

class _PrinterConfigScreenState extends State<PrinterConfigScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _ipController = TextEditingController();
  final _portController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isTesting = false;
  bool _testSuccess = false;
  bool _testDone = false;

  List<UsbDevice> _usbDevices = [];
  UsbDevice? _selectedUsbDevice;
  bool _loadingUsb = false;
  bool _usbConnecting = false;

  @override
  void initState() {
    super.initState();
    final isUsb = widget.currentConfig?.connectionType == ConnectionType.usb;
    _tabController = TabController(length: 2, vsync: this, initialIndex: isUsb ? 1 : 0);

    final config = widget.currentConfig;
    _ipController.text = config?.ipAddress ?? '192.168.1.100';
    _portController.text = config?.port.toString() ?? '9100';
    _nameController.text = config?.name ?? 'EASY LABEL Wifi';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _ipController.dispose();
    _portController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _testWifiConnection() async {
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 9100;

    if (ip.isEmpty) {
      _showSnackBar('Ingresá la dirección IP', Colors.orange);
      return;
    }

    setState(() {
      _isTesting = true;
      _testDone = false;
    });

    try {
      final success = await widget.wifiService.testConnection(ip, port);
      if (mounted) {
        setState(() {
          _testSuccess = success;
          _testDone = true;
        });
        _showSnackBar(
          success ? '✓ Impresora encontrada en $ip:$port' : '✗ No se pudo conectar a $ip:$port',
          success ? Colors.green : Colors.red,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testSuccess = false;
          _testDone = true;
        });
        _showSnackBar('Error: ${e.toString()}', Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  void _saveWifiConfig() {
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 9100;
    final name = _nameController.text.trim().isEmpty ? 'EASY LABEL Wifi' : _nameController.text.trim();

    if (ip.isEmpty) {
      _showSnackBar('Ingresá la dirección IP', Colors.orange);
      return;
    }

    final config = PrinterConfig(
      name: name,
      connectionType: ConnectionType.wifi,
      ipAddress: ip,
      port: port,
    );

    Navigator.pop(context, config);
  }

  Future<void> _loadUsbDevices() async {
    setState(() => _loadingUsb = true);
    try {
      final devices = await widget.usbService.getAvailableDevices();
      if (mounted) setState(() => _usbDevices = devices);
    } finally {
      if (mounted) setState(() => _loadingUsb = false);
    }
  }

  Future<void> _connectUsb(UsbDevice device) async {
    setState(() => _usbConnecting = true);
    try {
      final success = await widget.usbService.connect(device);
      if (mounted) {
        if (success) {
          final config = PrinterConfig(
            name: device.productName ?? 'EASY LABEL USB',
            connectionType: ConnectionType.usb,
            ipAddress: '',
            port: 0,
            usbDeviceId: device.deviceId,
          );
          _showSnackBar('✓ Impresora USB conectada', Colors.green);
          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted) Navigator.pop(context, config);
        } else {
          _showSnackBar('No se pudo conectar al dispositivo USB', Colors.red);
        }
      }
    } finally {
      if (mounted) setState(() => _usbConnecting = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Sansation')),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CONFIGURAR IMPRESORA'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontFamily: 'Sansation', fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.wifi), text: 'WiFi'),
            Tab(icon: Icon(Icons.usb), text: 'USB'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildWifiTab(theme),
          _buildUsbTab(theme),
        ],
      ),
    );
  }

  Widget _buildWifiTab(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _buildSectionLabel('NOMBRE DE LA IMPRESORA'),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nombre visible',
              hintText: 'EASY LABEL Wifi',
              prefixIcon: Icon(Icons.label_outline),
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionLabel('DIRECCIÓN DE RED'),
          const SizedBox(height: 8),
          TextField(
            controller: _ipController,
            decoration: const InputDecoration(
              labelText: 'Dirección IP',
              hintText: '192.168.1.100',
              prefixIcon: Icon(Icons.router_outlined),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d\.]')),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _portController,
            decoration: const InputDecoration(
              labelText: 'Puerto',
              hintText: '9100',
              prefixIcon: Icon(Icons.settings_ethernet),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 24),
          _buildConnectionTip(),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isTesting ? null : _testWifiConnection,
                  icon: _isTesting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _testDone ? (_testSuccess ? Icons.check_circle : Icons.error_outline) : Icons.wifi_find,
                          size: 18,
                        ),
                  label: Text(_isTesting ? 'Probando...' : 'Probar conexión'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _testDone
                        ? (_testSuccess ? Colors.green : Colors.red)
                        : theme.colorScheme.primary,
                    side: BorderSide(
                      color: _testDone
                          ? (_testSuccess ? Colors.green : Colors.red)
                          : theme.colorScheme.primary,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _saveWifiConfig,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Guardar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUsbTab(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _buildSectionLabel('DISPOSITIVOS USB'),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _loadingUsb ? null : _loadUsbDevices,
            icon: _loadingUsb
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.search, size: 18),
            label: Text(_loadingUsb ? 'Buscando...' : 'Buscar dispositivos USB'),
          ),
          const SizedBox(height: 16),
          if (_usbDevices.isEmpty && !_loadingUsb)
            _buildEmptyUsbState()
          else
            Expanded(
              child: ListView.separated(
                itemCount: _usbDevices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) => _buildUsbDeviceTile(_usbDevices[i], theme),
              ),
            ),
          const SizedBox(height: 16),
          _buildUsbTip(),
        ],
      ),
    );
  }

  Widget _buildUsbDeviceTile(UsbDevice device, ThemeData theme) {
    final isSelected = _selectedUsbDevice?.deviceId == device.deviceId;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: ListTile(
        leading: Icon(Icons.usb, color: theme.colorScheme.primary),
        title: Text(
          device.productName ?? 'Dispositivo USB',
          style: const TextStyle(fontFamily: 'Sansation', fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'ID: ${device.deviceId ?? "—"}  |  VID: ${device.vid?.toRadixString(16).toUpperCase() ?? "—"}',
          style: const TextStyle(fontFamily: 'Sansation', fontSize: 12),
        ),
        trailing: _usbConnecting && isSelected
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : ElevatedButton(
                onPressed: () {
                  setState(() => _selectedUsbDevice = device);
                  _connectUsb(device);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Conectar'),
              ),
      ),
    );
  }

  Widget _buildEmptyUsbState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.usb_off, size: 48, color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 12),
          Text(
            'Sin dispositivos USB',
            style: TextStyle(
              fontFamily: 'Sansation',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Conectá la impresora por USB y presioná Buscar',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Sansation',
              fontSize: 13,
              color: Colors.white.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionTip() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline,
              size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'La impresora y el celular deben estar en la misma red WiFi. '
              'Verificá la IP en el menú de la impresora (Info de red o imprimir configuración).',
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsbTip() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline,
              size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Usá un cable USB-OTG para conectar la impresora al celular. '
              'El sistema te pedirá permiso de acceso al dispositivo USB.',
              style: TextStyle(
                fontFamily: 'Sansation',
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
                height: 1.5,
              ),
            ),
          ),
        ],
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
