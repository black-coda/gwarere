import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wobbo/wobbo.dart';

import 'client.dart';
import 'core/game_audio.dart';
import 'core/theme.dart';
import 'core/wobbo_localizations.dart';
import 'features/lobby/data/lobby_tour_store.dart';
import 'features/lobby/data/room_repository.dart';
import 'features/onboarding/onboarding_store.dart';
import 'features/session/player_character_store.dart';
import 'features/session/player_name_store.dart';
import 'features/session/session_cubit.dart';
import 'features/session/session_repository.dart';
import 'features/session/view/session_gate.dart';
import 'ui/game_character.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadGameCharacters();
  await initializeClient();
  GameAudio.instance.attach(AssetGameAudioBackend());
  final sessionCubit = SessionCubit(
    repository: ClientSessionRepository(client),
    nameStore: SharedPreferencesPlayerNameStore(),
    characterStore: SharedPreferencesPlayerCharacterStore(),
    onboardingStore: SharedPreferencesOnboardingStore(),
  )..start();
  final roomRepository = ClientRoomRepository(client);
  runApp(
    GwarereApp(
      sessionCubit: sessionCubit,
      roomRepository: roomRepository,
      lobbyTourStore: SharedPreferencesLobbyTourStore(),
    ),
  );
}

class GwarereApp extends StatelessWidget {
  const GwarereApp({
    super.key,
    required this.sessionCubit,
    required this.roomRepository,
    required this.lobbyTourStore,
  });

  final SessionCubit sessionCubit;
  final RoomRepository roomRepository;
  final LobbyTourStore lobbyTourStore;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sessionCubit,
      child: MaterialApp(
        title: 'Gwaréré',
        debugShowCheckedModeBanner: false,
        theme: gwarereLight(),
        darkTheme: gwarereDark(),
        themeMode: ThemeMode.system,
        localizationsDelegates: wobboLocalizationsDelegates,
        builder: (context, child) => LookAtPointer(child: child!),
        home: SessionGate(
          roomRepository: roomRepository,
          lobbyTourStore: lobbyTourStore,
        ),
      ),
    );
  }
}
