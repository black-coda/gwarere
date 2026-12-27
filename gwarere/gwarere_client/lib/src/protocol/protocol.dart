/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'rooms/created_room.dart' as _ivv9pe6y;
import 'rooms/player.dart' as _i3og85at;
import 'rooms/player_view.dart' as _itcqqvrb;
import 'rooms/room.dart' as _ix383f3m;
import 'rooms/room_error_code.dart' as _iju1rdg2;
import 'rooms/room_exception.dart' as _ivgvjqjf;
import 'rooms/room_status.dart' as _iq9fqyv5;
import 'rooms/room_view.dart' as _i46apeqh;
import 'rooms/round.dart' as _ikl14k3h;
export 'games/game_view.dart';
export 'rooms/created_room.dart';
export 'rooms/player.dart';
export 'rooms/player_view.dart';
export 'rooms/room.dart';
export 'rooms/room_error_code.dart';
export 'rooms/room_exception.dart';
export 'rooms/room_status.dart';
export 'rooms/room_view.dart';
export 'rooms/round.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ivv9pe6y.CreatedRoom>,
          _isc.getType<_i3og85at.Player>,
          _isc.getType<_itcqqvrb.PlayerView>,
          _isc.getType<_ix383f3m.Room>,
          _isc.getType<_iju1rdg2.RoomErrorCode>,
          _isc.getType<_ivgvjqjf.RoomException>,
          _isc.getType<_iq9fqyv5.RoomStatus>,
          _isc.getType<_i46apeqh.RoomView>,
          _isc.getType<_ikl14k3h.Round>,
          _isc.getType<_ivv9pe6y.CreatedRoom?>,
          _isc.getType<_i3og85at.Player?>,
          _isc.getType<_itcqqvrb.PlayerView?>,
          _isc.getType<_ix383f3m.Room?>,
          _isc.getType<_iju1rdg2.RoomErrorCode?>,
          _isc.getType<_ivgvjqjf.RoomException?>,
          _isc.getType<_iq9fqyv5.RoomStatus?>,
          _isc.getType<_i46apeqh.RoomView?>,
          _isc.getType<_ikl14k3h.Round?>,
          _isc.getType<List<_itcqqvrb.PlayerView>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'CreatedRoom',
          'Player',
          'PlayerView',
          'Room',
          'RoomErrorCode',
          'RoomException',
          'RoomStatus',
          'RoomView',
          'Round',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ivv9pe6y.CreatedRoom) {
      return _ivv9pe6y.CreatedRoom.fromJson(data) as T;
    }
    if (t == _i3og85at.Player) {
      return _i3og85at.Player.fromJson(data) as T;
    }
    if (t == _itcqqvrb.PlayerView) {
      return _itcqqvrb.PlayerView.fromJson(data) as T;
    }
    if (t == _ix383f3m.Room) {
      return _ix383f3m.Room.fromJson(data) as T;
    }
    if (t == _iju1rdg2.RoomErrorCode) {
      return _iju1rdg2.RoomErrorCode.fromJson(data) as T;
    }
    if (t == _ivgvjqjf.RoomException) {
      return _ivgvjqjf.RoomException.fromJson(data) as T;
    }
    if (t == _iq9fqyv5.RoomStatus) {
      return _iq9fqyv5.RoomStatus.fromJson(data) as T;
    }
    if (t == _i46apeqh.RoomView) {
      return _i46apeqh.RoomView.fromJson(data) as T;
    }
    if (t == _ikl14k3h.Round) {
      return _ikl14k3h.Round.fromJson(data) as T;
    }
    if (t == _isc.getType<_ivv9pe6y.CreatedRoom?>()) {
      return (data != null ? _ivv9pe6y.CreatedRoom.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i3og85at.Player?>()) {
      return (data != null ? _i3og85at.Player.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_itcqqvrb.PlayerView?>()) {
      return (data != null ? _itcqqvrb.PlayerView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ix383f3m.Room?>()) {
      return (data != null ? _ix383f3m.Room.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iju1rdg2.RoomErrorCode?>()) {
      return (data != null ? _iju1rdg2.RoomErrorCode.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ivgvjqjf.RoomException?>()) {
      return (data != null ? _ivgvjqjf.RoomException.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iq9fqyv5.RoomStatus?>()) {
      return (data != null ? _iq9fqyv5.RoomStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i46apeqh.RoomView?>()) {
      return (data != null ? _i46apeqh.RoomView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikl14k3h.Round?>()) {
      return (data != null ? _ikl14k3h.Round.fromJson(data) : null) as T;
    }
    if (t == List<_itcqqvrb.PlayerView>) {
      return (data as List)
              .map((e) => deserialize<_itcqqvrb.PlayerView>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ivv9pe6y.CreatedRoom => 'CreatedRoom',
      _i3og85at.Player => 'Player',
      _itcqqvrb.PlayerView => 'PlayerView',
      _ix383f3m.Room => 'Room',
      _iju1rdg2.RoomErrorCode => 'RoomErrorCode',
      _ivgvjqjf.RoomException => 'RoomException',
      _iq9fqyv5.RoomStatus => 'RoomStatus',
      _i46apeqh.RoomView => 'RoomView',
      _ikl14k3h.Round => 'Round',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('gwarere.', '');
    }

    switch (data) {
      case _ivv9pe6y.CreatedRoom():
        return 'CreatedRoom';
      case _i3og85at.Player():
        return 'Player';
      case _itcqqvrb.PlayerView():
        return 'PlayerView';
      case _ix383f3m.Room():
        return 'Room';
      case _iju1rdg2.RoomErrorCode():
        return 'RoomErrorCode';
      case _ivgvjqjf.RoomException():
        return 'RoomException';
      case _iq9fqyv5.RoomStatus():
        return 'RoomStatus';
      case _i46apeqh.RoomView():
        return 'RoomView';
      case _ikl14k3h.Round():
        return 'Round';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'CreatedRoom') {
      return deserialize<_ivv9pe6y.CreatedRoom>(data['data']);
    }
    if (dataClassName == 'Player') {
      return deserialize<_i3og85at.Player>(data['data']);
    }
    if (dataClassName == 'PlayerView') {
      return deserialize<_itcqqvrb.PlayerView>(data['data']);
    }
    if (dataClassName == 'Room') {
      return deserialize<_ix383f3m.Room>(data['data']);
    }
    if (dataClassName == 'RoomErrorCode') {
      return deserialize<_iju1rdg2.RoomErrorCode>(data['data']);
    }
    if (dataClassName == 'RoomException') {
      return deserialize<_ivgvjqjf.RoomException>(data['data']);
    }
    if (dataClassName == 'RoomStatus') {
      return deserialize<_iq9fqyv5.RoomStatus>(data['data']);
    }
    if (dataClassName == 'RoomView') {
      return deserialize<_i46apeqh.RoomView>(data['data']);
    }
    if (dataClassName == 'Round') {
      return deserialize<_ikl14k3h.Round>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('gwarere', this);
    _iacc.Protocol().registerHostProtocol('gwarere', this);
  }

  @override
  String getModuleName() => 'gwarere';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
