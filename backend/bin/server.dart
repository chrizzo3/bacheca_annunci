import 'dart:async';
import 'dart:io';

import 'package:bacheca_annunci_backend/server.dart';

Future<void> main(List<String> args) async {
  final host = Platform.environment['HOST'] ?? '0.0.0.0';
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 3000;
  final dataDirPath = Platform.environment['DATA_DIR'] ?? 'data';

  final server = await startBackendServer(
    host: host,
    port: port,
    dataDirPath: dataDirPath,
  );

  print('============================================================');
  print('  Bacheca Annunci Backend avviato sulla porta ${server.port}');
  print('  Persistenza dati: ${server.store.dataDir.absolute.path}');
  print('------------------------------------------------------------');
  print('  URL locale:     http://localhost:${server.port}');
  print('  URL Emulatore:  http://10.0.2.2:${server.port}');

  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        print('  URL Rete LAN (${iface.name}): http://${addr.address}:${server.port}');
      }
    }
  } catch (_) {
    // Ignore network interface discovery errors
  }

  print('============================================================');
  print('Premi Ctrl+C per arrestare il server.');

  final completer = Completer<void>();

  void handleSignal(ProcessSignal signal) {
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  final sigintSub = ProcessSignal.sigint.watch().listen(handleSignal);
  final sigtermSub = !Platform.isWindows
      ? ProcessSignal.sigterm.watch().listen(handleSignal)
      : null;
  await completer.future;
  await sigintSub.cancel();
  await sigtermSub?.cancel();
  print('\nArresto del server in corso...');
  await server.close(force : true);
  print('Server arrestato.');
}
