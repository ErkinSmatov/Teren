// Spike: проверка связки dartvex + Convex Auth v1 на dev-деплойменте.
// ignore_for_file: avoid_print
// Запуск: CONVEX_URL=https://<dev>.convex.cloud dart run tool/spike.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:dartvex/dartvex.dart';
import 'package:teren/core/convex/convex_auth_provider.dart';

class MemoryStore implements AuthTokenStore {
  ConvexAuthTokens? tokens;
  @override
  Future<ConvexAuthTokens?> read() async => tokens;
  @override
  Future<void> write(ConvexAuthTokens? t) async => tokens = t;
}

Future<void> main() async {
  final url = Platform.environment['CONVEX_URL']!;
  final store = MemoryStore();
  final provider = ConvexAuthV1Provider(deploymentUrl: url, store: store);
  final client = ConvexClient(url).withAuth(provider, disposeClient: true);

  provider.prepareSignIn('anonymous');
  await client.login();
  print('1. anonymous sign-in: OK');

  final profile = await client.query('profiles/getProfile:default');
  print(
    '2. query getProfile (auth): OK, value=${profile == null ? 'null' : 'profile'}',
  );

  final sub = client.subscribe('profiles/getProfile:default');
  final first = await sub.stream.first.timeout(const Duration(seconds: 10));
  print('3. subscription first result: ${first.runtimeType}');
  sub.cancel();

  final storage = ConvexStorage(client);
  final storageId = await storage.uploadFile(
    uploadUrlAction: 'storage/generateUploadUrl:default',
    bytes: Uint8List.fromList(List.filled(1024, 7)),
    contentType: 'application/octet-stream',
  );
  print('4. upload to storage: OK, id=${storageId.substring(0, 6)}…');

  final before = store.tokens!.refreshToken;
  final refreshed = await provider.loginFromCache(onIdToken: (_) {});
  final rotated = refreshed.refreshToken != before;
  print('5. refresh token rotation: ${rotated ? 'OK' : 'FAIL'}');

  await client.logout();
  print('6. sign-out: OK');
  exit(0);
}
