import 'dart:async';

import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:gwarere_server/src/rooms/room_rules.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given the room endpoints',
    (sessionBuilder, endpoints) {
      TestSessionBuilder asUser(String userId) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(userId, {}),
      );

      final host = asUser('host-1');
      final guest = asUser('guest-1');

      Future<CreatedRoom> createRoom({
        TestSessionBuilder? session,
        String name = 'Ada',
        String gameId = 'npat',
        int duplicatePoints = 5,
      }) {
        return endpoints.room.createRoom(
          session ?? host,
          name,
          gameId,
          duplicatePoints,
        );
      }

      Matcher roomError(RoomErrorCode code, String message) {
        return isA<RoomException>()
            .having((e) => e.code, 'code', code)
            .having((e) => e.message, 'message', message);
      }

      Future<void> waitUntil(bool Function() condition) async {
        for (var i = 0; i < 200 && !condition(); i++) {
          await flushEventQueue();
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(condition(), isTrue, reason: 'condition was not met in time');
      }

      setUp(() async {
        final session = sessionBuilder.build();
        await Round.db.deleteWhere(session, where: (t) => t.id > 0);
        await Player.db.deleteWhere(session, where: (t) => t.id > 0);
        await Room.db.deleteWhere(session, where: (t) => t.id > 0);
      });

      group('when signed out', () {
        test('then every room endpoint is refused', () async {
          final signedOut = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          );

          await expectLater(
            endpoints.room.createRoom(signedOut, 'Ada', 'npat', 5),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.room.joinRoom(signedOut, 'ABCD', 'Ada'),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.room.leaveRoom(signedOut, 1),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.room.watchRoom(signedOut, 1),
            emitsError(isA<ServerpodUnauthenticatedException>()),
          );
        });
      });

      group('when creating a room', () {
        test('then the room and host player are saved', () async {
          final created = await createRoom();
          final session = sessionBuilder.build();

          expect(created.roomId, greaterThan(0));
          expect(created.code, hasLength(RoomRules.codeLength));
          expect(RoomRules.isWellFormedCode(created.code), isTrue);

          final room = await Room.db.findById(session, created.roomId);
          expect(room?.code, created.code);
          expect(room?.hostId, 'host-1');
          expect(room?.status, RoomStatus.lobby);
          expect(room?.gameId, 'npat');
          expect(room?.duplicatePoints, 5);
          expect(room?.version, 0);

          final players = await Player.db.find(session);
          expect(players, hasLength(1));
          expect(players.single.roomId, created.roomId);
          expect(players.single.userId, 'host-1');
          expect(players.single.name, 'Ada');
          expect(players.single.score, 0);
        });

        test('then the name is cleaned before it is saved', () async {
          final created = await createRoom(name: '  Ada   Lovelace ');
          final session = sessionBuilder.build();

          final player = await Player.db.findFirstRow(
            session,
            where: (t) => t.roomId.equals(created.roomId),
          );
          expect(player?.name, 'Ada Lovelace');
        });

        test('then a blank name is refused', () async {
          await expectLater(
            createRoom(name: '   '),
            throwsA(roomError(RoomErrorCode.invalidInput, 'Pick a name.')),
          );
          expect(await Room.db.count(sessionBuilder.build()), 0);
        });

        test('then a long name is refused', () async {
          await expectLater(
            createRoom(name: 'a' * 21),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Use 20 characters or fewer for your name.',
              ),
            ),
          );
        });

        test('then an odd duplicate point value is refused', () async {
          await expectLater(
            createRoom(duplicatePoints: 3),
            throwsA(
              roomError(
                RoomErrorCode.invalidInput,
                'Duplicate answers must be worth 5, 0 or -5 points.',
              ),
            ),
          );
        });
      });

      group('when joining a room', () {
        test('then a guest joins with a code typed in any case', () async {
          final created = await createRoom();
          final typedCode = ' ${created.code.toLowerCase()} ';

          final roomId = await endpoints.room.joinRoom(
            guest,
            typedCode,
            'Tobi',
          );
          final session = sessionBuilder.build();

          expect(roomId, created.roomId);
          final players = await Player.db.find(
            session,
            where: (t) => t.roomId.equals(created.roomId),
            orderBy: (t) => t.id,
          );
          expect(players.map((p) => p.name), ['Ada', 'Tobi']);

          final room = await Room.db.findById(session, created.roomId);
          expect(room?.version, 1);
        });

        test('then a wrong code gives the friendly message', () async {
          await createRoom();

          await expectLater(
            endpoints.room.joinRoom(guest, 'ZZZZ', 'Tobi'),
            throwsA(
              roomError(
                RoomErrorCode.roomNotFound,
                'No room has this code. Check it and try again.',
              ),
            ),
          );
          expect(await Player.db.count(sessionBuilder.build()), 1);
        });

        test('then joining twice with the same name changes nothing', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');

          final again = await endpoints.room.joinRoom(
            guest,
            created.code,
            'Tobi',
          );
          final session = sessionBuilder.build();
          final room = await Room.db.findById(session, created.roomId);
          final players = await Player.db.find(
            session,
            where: (t) => t.roomId.equals(created.roomId),
          );

          expect(again, created.roomId);
          expect(players, hasLength(2));
          expect(room?.version, 1);
        });

        test('then joining again with a new name updates it', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');
          await endpoints.room.joinRoom(guest, created.code, 'Tobi New');

          final session = sessionBuilder.build();
          final player = await Player.db.findFirstRow(
            session,
            where: (t) =>
                t.roomId.equals(created.roomId) & t.userId.equals('guest-1'),
          );
          final room = await Room.db.findById(session, created.roomId);

          expect(player?.name, 'Tobi New');
          expect(room?.version, 2);
        });

        test('then a new player cannot join a started game', () async {
          final created = await createRoom();
          final session = sessionBuilder.build();
          final room = await Room.db.findById(session, created.roomId);
          await Room.db.updateRow(
            session,
            room!.copyWith(status: RoomStatus.playing),
          );

          await expectLater(
            endpoints.room.joinRoom(guest, created.code, 'Tobi'),
            throwsA(
              roomError(
                RoomErrorCode.alreadyStarted,
                'This game has already started. Ask for a new room code.',
              ),
            ),
          );
        });

        test('then a member can return to a started game', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');
          final session = sessionBuilder.build();
          final room = await Room.db.findById(session, created.roomId);
          await Room.db.updateRow(
            session,
            room!.copyWith(status: RoomStatus.playing, version: 2),
          );

          final roomId = await endpoints.room.joinRoom(
            guest,
            created.code,
            'Tobi',
          );

          expect(roomId, created.roomId);
          final stored = await Room.db.findById(session, created.roomId);
          expect(stored?.version, 2);
        });

        test('then the host can join their own room by code', () async {
          final created = await createRoom();

          final roomId = await endpoints.room.joinRoom(
            host,
            created.code,
            'Ada',
          );

          expect(roomId, created.roomId);
          expect(await Player.db.count(sessionBuilder.build()), 1);
        });
      });

      group('when a player leaves', () {
        test('then a guest is removed and the room moves on', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');

          await endpoints.room.leaveRoom(guest, created.roomId);
          final session = sessionBuilder.build();
          final players = await Player.db.find(session);
          final room = await Room.db.findById(session, created.roomId);

          expect(players.map((p) => p.userId), ['host-1']);
          expect(room?.hostId, 'host-1');
          expect(room?.version, 2);
        });

        test(
          'then the next player becomes host when the host leaves',
          () async {
            final created = await createRoom();
            await endpoints.room.joinRoom(guest, created.code, 'Tobi');

            await endpoints.room.leaveRoom(host, created.roomId);
            final session = sessionBuilder.build();
            final players = await Player.db.find(session);
            final room = await Room.db.findById(session, created.roomId);

            expect(players.map((p) => p.userId), ['guest-1']);
            expect(room?.hostId, 'guest-1');
            expect(room?.version, 2);
          },
        );

        test('then the last player leaving deletes the room', () async {
          final created = await createRoom();
          final session = sessionBuilder.build();
          await Round.db.insertRow(
            session,
            Round(
              roomId: created.roomId,
              number: 1,
              stateJson: '{}',
              deadline: null,
            ),
          );

          await endpoints.room.leaveRoom(host, created.roomId);

          expect(await Room.db.findById(session, created.roomId), isNull);
          expect(await Player.db.count(session), 0);
          expect(await Round.db.count(session), 0);
        });

        test('then a non-member cannot leave the room', () async {
          final created = await createRoom();

          await expectLater(
            endpoints.room.leaveRoom(guest, created.roomId),
            throwsA(
              roomError(RoomErrorCode.notMember, 'You are not in this room.'),
            ),
          );
        });
      });

      group('when watching a room', () {
        test('then the first view has the code, players and host', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');
          final watcher = asUser('guest-1');

          final views = <RoomView>[];
          final subscription = endpoints.room
              .watchRoom(watcher, created.roomId)
              .listen(views.add);
          await waitUntil(() => views.isNotEmpty);
          await subscription.cancel();
          final view = views.first;

          expect(
            view,
            isA<RoomView>()
                .having((v) => v.roomId, 'roomId', created.roomId)
                .having((v) => v.code, 'code', created.code)
                .having((v) => v.status, 'status', RoomStatus.lobby)
                .having((v) => v.hostId, 'hostId', 'host-1')
                .having((v) => v.gameId, 'gameId', 'npat')
                .having((v) => v.duplicatePoints, 'duplicatePoints', 5)
                .having((v) => v.version, 'version', 1)
                .having(
                  (v) => v.players.map((p) => '${p.name}:${p.isHost}').toList(),
                  'players',
                  ['Ada:true', 'Tobi:false'],
                ),
          );
        });

        test('then a watcher receives a new view when someone joins', () async {
          final created = await createRoom();
          final watcher = endpoints.room.watchRoom(host, created.roomId);
          await flushEventQueue();

          await endpoints.room.joinRoom(guest, created.code, 'Tobi');

          await expectLater(
            watcher.take(2),
            emitsInOrder([
              isA<RoomView>().having((v) => v.players, 'players', hasLength(1)),
              isA<RoomView>().having((v) => v.version, 'version', 1).having(
                (v) => v.players.map((p) => p.name).toList(),
                'players',
                ['Ada', 'Tobi'],
              ),
            ]),
          );
        });

        test('then a new host is shown after the host leaves', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');
          final guestWatcher = asUser('guest-1');

          final updates = <RoomView>[];
          final done = Completer<void>();
          final subscription = endpoints.room
              .watchRoom(guestWatcher, created.roomId)
              .listen(updates.add, onDone: done.complete);
          await waitUntil(() => updates.isNotEmpty);

          await endpoints.room.leaveRoom(host, created.roomId);
          await waitUntil(() => updates.length >= 2);
          await subscription.cancel();
          expect(done.isCompleted, isFalse);

          expect(updates, hasLength(2));
          expect(updates.first.hostId, 'host-1');
          expect(
            updates.last.hostId,
            'guest-1',
            reason: 'the guest should see that they are the host now',
          );
          expect(
            updates.last.players
                .singleWhere((p) => p.userId == 'guest-1')
                .isHost,
            isTrue,
          );
          expect(updates.last.players, hasLength(1));
        });

        test('then an outsider cannot watch', () async {
          final created = await createRoom();
          final outsider = asUser('outsider-1');

          await expectLater(
            endpoints.room.watchRoom(outsider, created.roomId),
            emitsError(
              roomError(RoomErrorCode.notMember, 'You are not in this room.'),
            ),
          );
        });

        test('then the stream closes when the watcher leaves', () async {
          final created = await createRoom();
          await endpoints.room.joinRoom(guest, created.code, 'Tobi');
          final watcher = asUser('guest-1');

          final views = <RoomView>[];
          final done = Completer<void>();
          final subscription = endpoints.room
              .watchRoom(watcher, created.roomId)
              .listen(views.add, onDone: done.complete);
          await flushEventQueue();

          await endpoints.room.leaveRoom(watcher, created.roomId);
          await done.future.timeout(const Duration(seconds: 5));
          await subscription.cancel();

          expect(views, hasLength(1));
        });
      });

      group('when a user guesses room codes', () {
        test('then ten wrong tries stop further joins for a minute', () async {
          final guesser = asUser('guesser-1');
          await createRoom();

          for (var i = 0; i < RoomRules.maxJoinFailures; i++) {
            await expectLater(
              endpoints.room.joinRoom(guesser, 'ZZZZ', 'Guesser'),
              throwsA(
                roomError(
                  RoomErrorCode.roomNotFound,
                  RoomRules.unknownRoomMessage,
                ),
              ),
            );
          }

          final created = await createRoom(session: host, name: 'Ada');
          await expectLater(
            endpoints.room.joinRoom(guesser, created.code, 'Guesser'),
            throwsA(
              roomError(
                RoomErrorCode.rateLimited,
                RoomRules.tooManyTriesMessage,
              ),
            ),
          );
        });

        test('then a correct join clears earlier failures', () async {
          final guesser = asUser('guesser-2');
          final created = await createRoom();

          for (var i = 0; i < RoomRules.maxJoinFailures - 1; i++) {
            await expectLater(
              endpoints.room.joinRoom(guesser, 'ZZZZ', 'Guesser'),
              throwsA(
                roomError(
                  RoomErrorCode.roomNotFound,
                  RoomRules.unknownRoomMessage,
                ),
              ),
            );
          }

          await endpoints.room.joinRoom(guesser, created.code, 'Guesser');

          for (var i = 0; i < RoomRules.maxJoinFailures - 1; i++) {
            await expectLater(
              endpoints.room.joinRoom(guesser, 'YYYY', 'Guesser'),
              throwsA(
                roomError(
                  RoomErrorCode.roomNotFound,
                  RoomRules.unknownRoomMessage,
                ),
              ),
            );
          }
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
