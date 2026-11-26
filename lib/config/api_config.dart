import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Configuración del servidor Laravel con detección automática.
///
/// Orden de búsqueda al iniciar la app:
///   1. La última IP que funcionó (guardada en el teléfono).
///   2. 127.0.0.1 (teléfono conectado por USB con `adb reverse`).
///   3. 10.0.2.2 (emulador de Android).
///   4. Escaneo de la red Wi-Fi local (o del hotspot del teléfono) buscando el backend
///      en el puerto configurado. Así la app funciona sin cable USB.
class ApiConfig {
  static const String usbAdbIp = '127.0.0.1';
  static const String emulatorIp = '10.0.2.2';
  static const String defaultPort = '8000';

  static String _serverIp = usbAdbIp;
  static String _serverPort = defaultPort;

  static String get baseUrl => 'http://$_serverIp:$_serverPort/api';
  static String get serverIp => _serverIp;
  static String get serverPort => _serverPort;

  static Future<String?>? _ready;

  /// Búsqueda inicial del servidor. Se lanza al abrir la app sin bloquear la
  /// primera pantalla; el login la espera antes de enviar credenciales.
  static Future<String?> get ready => _ready ??= loadConfig();

  static Future<String?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    _serverIp = prefs.getString('server_ip') ?? usbAdbIp;
    _serverPort = prefs.getString('server_port') ?? defaultPort;

    return autoDetectServer();
  }

  static Future<void> setServerIp(String ip, {String port = defaultPort}) async {
    _serverIp = ip.trim();
    _serverPort = port.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_ip', _serverIp);
    await prefs.setString('server_port', _serverPort);
  }

  /// Busca un backend que responda y lo guarda. Devuelve la IP encontrada o null.
  static Future<String?> autoDetectServer() async {
    final candidates = <String>{_serverIp, usbAdbIp, emulatorIp}.toList();

    // Se prueban en paralelo, pero se respeta el orden de prioridad.
    final results = await Future.wait(candidates.map((ip) => isServerReachable(ip, _serverPort)));
    for (var i = 0; i < candidates.length; i++) {
      if (results[i]) {
        await setServerIp(candidates[i], port: _serverPort);
        return candidates[i];
      }
    }

    final lanIp = await _scanLocalNetwork(_serverPort);
    if (lanIp != null) {
      await setServerIp(lanIp, port: _serverPort);
    }
    return lanIp;
  }

  /// Comprueba la ruta de salud de Laravel (`/up`).
  static Future<bool> isServerReachable(
    String ip,
    String port, {
    Duration timeout = const Duration(milliseconds: 900),
  }) async {
    if (ip.isEmpty) return false;
    try {
      final response = await http.get(Uri.parse('http://$ip:$port/up')).timeout(timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Recorre la subred /24 del Wi-Fi del teléfono buscando el puerto del backend abierto.
  static Future<String?> _scanLocalNetwork(String port) async {
    final portNumber = int.tryParse(port);
    if (portNumber == null) return null;

    final List<NetworkInterface> interfaces;
    try {
      interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    } catch (_) {
      return null;
    }

    // Primero el Wi-Fi o el hotspot del teléfono; las interfaces de datos móviles
    // (rmnet, ccmni) usan IP privadas del operador y nunca tienen el backend.
    final lanInterfaces = interfaces.where((i) => !_isCellularInterface(i.name)).toList()
      ..sort((a, b) => _interfacePriority(a.name).compareTo(_interfacePriority(b.name)));

    for (final interface in lanInterfaces) {
      for (final address in interface.addresses) {
        final ownIp = address.address;
        if (!_isPrivateLanAddress(ownIp)) continue;

        final prefix = ownIp.substring(0, ownIp.lastIndexOf('.'));
        final hosts = [
          for (var host = 1; host <= 254; host++)
            if ('$prefix.$host' != ownIp) '$prefix.$host',
        ];

        // Lotes de 64 conexiones para no saturar el teléfono.
        for (var start = 0; start < hosts.length; start += 64) {
          final batch = hosts.sublist(start, (start + 64).clamp(0, hosts.length));
          final open = await Future.wait(batch.map((ip) => _isPortOpen(ip, portNumber)));

          for (var i = 0; i < batch.length; i++) {
            if (open[i] && await isServerReachable(batch[i], port)) {
              return batch[i];
            }
          }
        }
      }
    }
    return null;
  }

  static Future<bool> _isPortOpen(String ip, int port) async {
    try {
      final socket = await Socket.connect(ip, port, timeout: const Duration(milliseconds: 400));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool _isCellularInterface(String name) {
    final lower = name.toLowerCase();
    return lower.startsWith('rmnet') || lower.startsWith('ccmni') || lower.startsWith('pdp');
  }

  /// wlan/ap/swlan (Wi-Fi o hotspot) antes que cualquier otra interfaz.
  static int _interfacePriority(String name) {
    final lower = name.toLowerCase();
    if (lower.startsWith('wlan') || lower.startsWith('ap') || lower.startsWith('swlan')) return 0;
    return 1;
  }

  static bool _isPrivateLanAddress(String ip) {
    if (ip.startsWith('192.168.') || ip.startsWith('10.')) return true;
    final parts = ip.split('.');
    if (parts.length == 4 && parts[0] == '172') {
      final second = int.tryParse(parts[1]) ?? 0;
      return second >= 16 && second <= 31;
    }
    return false;
  }
}
