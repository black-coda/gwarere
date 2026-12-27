import 'package:gwarere_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the room models', (sessionBuilder, endpoints) {
    test(
      'when a room, a player and a round are saved then they read back',
      () async {
        final session = sessionBuilder.build();

        final room = await Room.db.insertRow(
          session,
          Room(
            code: 'ABCD',
            hostId: 'host-1',
            status: RoomStatus.lobby,
            gameId: 'npat',
            duplicatePoints: 5,
            version: 0,
          ),
        );
        expect(room.id, isNotNull);
        final roomId = room.id!;

        final playerId = (await Player.db.insertRow(
          session,
          Player(
            roomId: roomId,
            userId: 'host-1',
            name: 'Ada',
            score: 0,
          ),
        )).id!;

        final roundId = (await Round.db.insertRow(
          session,
          Round(
            roomId: roomId,
            number: 1,
            stateJson: '{"letter":"A"}',
            deadline: DateTime.utc(2026, 12, 26, 21),
          ),
        )).id!;

        final storedRoom = await Room.db.findById(session, roomId);
        expect(storedRoom?.code, 'ABCD');
        expect(storedRoom?.status, RoomStatus.lobby);

        final storedPlayer = await Player.db.findById(session, playerId);
        expect(storedPlayer?.roomId, roomId);
        expect(storedPlayer?.name, 'Ada');

        final storedRound = await Round.db.findById(session, roundId);
        expect(storedRound?.roomId, roomId);
        expect(storedRound?.stateJson, '{"letter":"A"}');
        expect(storedRound?.deadline, DateTime.utc(2026, 12, 26, 21));
      },
    );

    test('when two rooms share a code then the second insert fails', () async {
      final session = sessionBuilder.build();

      Future<Room> insertRoom() => Room.db.insertRow(
        session,
        Room(
          code: 'SAME',
          hostId: 'host-1',
          status: RoomStatus.lobby,
          gameId: 'npat',
          duplicatePoints: 5,
          version: 0,
        ),
      );

      await insertRoom();
      await expectLater(insertRoom(), throwsA(isA<Exception>()));
    });

    test(
      'when a player joins a room twice then the second insert fails',
      () async {
        final session = sessionBuilder.build();

        final room = await Room.db.insertRow(
          session,
          Room(
            code: 'JOIN',
            hostId: 'host-1',
            status: RoomStatus.lobby,
            gameId: 'npat',
            duplicatePoints: 5,
            version: 0,
          ),
        );
        final roomId = room.id!;

        Future<Player> insertPlayer() => Player.db.insertRow(
          session,
          Player(
            roomId: roomId,
            userId: 'user-1',
            name: 'Ada',
            score: 0,
          ),
        );

        await insertPlayer();
        await expectLater(insertPlayer(), throwsA(isA<Exception>()));
      },
    );
  });
}
