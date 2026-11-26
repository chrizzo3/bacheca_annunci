import 'dart:io';

import 'package:shelf/shelf_io.dart' as shelf_io;

import 'api/api_router.dart';
import 'services/auth_service.dart';
import 'storage/data_store.dart';

class BackendServer {
  final HttpServer httpServer;
  final DataStore store;

  BackendServer({
    required this.httpServer,
    required this.store,
  });

  int get port => httpServer.port;

  Future<void> close({bool force = false}) => httpServer.close(force: force);
}

Future<BackendServer> startBackendServer({
  String host = '0.0.0.0',
  int port = 3000,
  String dataDirPath = 'data',
}) async {
  final store = DataStore(dataDirPath);
  await store.init();

  final auth = AuthService(store.jwtSecret);
  final router = ApiRouter(store: store, auth: auth);

  final httpServer = await shelf_io.serve(router.handler, host, port);
  return BackendServer(httpServer: httpServer, store: store);
}
