enum ConnectionType { wifi, usb }

class PrinterConfig {
  String name;
  ConnectionType connectionType;
  String ipAddress;
  int port;
  String? usbDevicePath;
  bool isConnected;

  PrinterConfig({
    this.name = 'EASY LABEL Wifi',
    this.connectionType = ConnectionType.wifi,
    this.ipAddress = '192.168.1.100',
    this.port = 9100,
    this.usbDevicePath,
    this.isConnected = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'connectionType': connectionType.index,
        'ipAddress': ipAddress,
        'port': port,
        'usbDevicePath': usbDevicePath,
      };

  factory PrinterConfig.fromJson(Map<String, dynamic> json) => PrinterConfig(
        name: json['name'] ?? 'EASY LABEL Wifi',
        connectionType: ConnectionType.values[json['connectionType'] ?? 0],
        ipAddress: json['ipAddress'] ?? '192.168.1.100',
        port: json['port'] ?? 9100,
        usbDevicePath: json['usbDevicePath'],
      );
}
