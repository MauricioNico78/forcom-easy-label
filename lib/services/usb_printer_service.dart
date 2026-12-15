import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';

class UsbPrinterService {
  UsbPort? _port;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  /// Returns list of connected USB devices that look like printers.
  Future<List<UsbDevice>> getAvailableDevices() async {
    return await UsbSerial.listDevices();
  }

  Future<bool> connect(UsbDevice device) async {
    await disconnect();
    try {
      _port = await device.create();
      if (_port == null) return false;
      bool opened = await _port!.open();
      if (!opened) return false;
      await _port!.setDTR(true);
      await _port!.setRTS(true);
      _port!.setPortParameters(
        9600,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );
      _isConnected = true;
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await _port?.close();
    } catch (_) {}
    _port = null;
    _isConnected = false;
  }

  Future<bool> sendTspl(String tspl) async {
    if (_port == null || !_isConnected) return false;
    try {
      await _port!.write(Uint8List.fromList(tspl.codeUnits));
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  Future<bool> sendBytes(Uint8List data) async {
    if (_port == null || !_isConnected) return false;
    try {
      await _port!.write(data);
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }
}
