import 'dart:io';
import 'dart:typed_data';

class WifiPrinterService {
  Socket? _socket;
  String _ip = '';
  int _port = 9100;
  bool _isConnected = false;

  bool get isConnected => _isConnected;
  String get currentIp => _ip;

  Future<bool> connect(String ip, [int port = 9100]) async {
    await disconnect();
    try {
      _socket = await Socket.connect(ip, port,
          timeout: const Duration(seconds: 5));
      _ip = ip;
      _port = port;
      _isConnected = true;
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await _socket?.close();
    } catch (_) {}
    _socket = null;
    _isConnected = false;
  }

  /// Send raw TSPL string to the printer.
  Future<bool> sendTspl(String tspl) async {
    if (_socket == null || !_isConnected) return false;
    try {
      _socket!.write(tspl);
      await _socket!.flush();
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  /// Send raw bytes (for bitmap / image data).
  Future<bool> sendBytes(Uint8List data) async {
    if (_socket == null || !_isConnected) return false;
    try {
      _socket!.add(data);
      await _socket!.flush();
      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  /// Test connection with a simple status request (no print).
  Future<bool> testConnection(String ip, [int port = 9100]) async {
    try {
      final sock = await Socket.connect(ip, port,
          timeout: const Duration(seconds: 3));
      await sock.close();
      return true;
    } catch (_) {
      return false;
    }
  }
}
