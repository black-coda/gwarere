import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/anonymous.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given anonymous sign-in', (sessionBuilder, endpoints) {
    setUp(() {
      AuthServices.set(
        tokenManagerBuilders: [
          JwtConfig(
            algorithm: JwtAlgorithm.hmacSha512(
              SecretKey('gwarere-test-jwt-key-0123456789abcdef'),
            ),
            refreshTokenHashPepper: 'gwarere-test-refresh-pepper-0123456789',
          ),
        ],
        identityProviderBuilders: const [AnonymousIdpConfig()],
      );
    });

    test(
      'when login is called then an account and tokens are created',
      () async {
        final session = sessionBuilder.build();

        final result = await endpoints.anonymousIdp.login(sessionBuilder);

        expect(result.authUserId, isNotNull);
        expect(result.token, isNotEmpty);
        expect(result.refreshToken, isNotNull);
        expect(result.authStrategy, 'jwt');
        expect(await AnonymousAccount.db.count(session), 1);
      },
    );
  }, rollbackDatabase: RollbackDatabase.disabled);
}
