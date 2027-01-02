import 'game_engine.dart';
import 'npat/npat_engine.dart';
import 'og/og_engine.dart';
import 'xo/xo_engine.dart';

/// Every online game the server can run, looked up by id.
class GameRegistry {
  GameRegistry(Iterable<GameEngine<Object>> engines)
    : _byId = {for (final engine in engines) engine.id: engine};

  /// The games registered for this build.
  factory GameRegistry.defaults() =>
      GameRegistry([NpatEngine(), OgEngine(), XoEngine()]);

  final Map<String, GameEngine<Object>> _byId;

  GameEngine<Object>? byId(String id) => _byId[id];

  Iterable<GameEngine<Object>> get all => _byId.values;
}
