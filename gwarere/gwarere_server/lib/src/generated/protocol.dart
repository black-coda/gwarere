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
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'games/game_view.dart' as _ia5qc9mn;
import 'games/npat/npat_answer_status.dart' as _in8jhgnd;
import 'games/npat/npat_answer_view.dart' as _ilkwrw46;
import 'games/npat/npat_answers.dart' as _iletvvfl;
import 'games/npat/npat_category.dart' as _iz6qot24;
import 'games/npat/npat_phase.dart' as _it2m4pyw;
import 'games/og/og_answer_view.dart' as _isnp2p62;
import 'games/og/og_grade.dart' as _isao772d;
import 'games/og/og_phase.dart' as _i03kydhs;
import 'games/player_action.dart' as _iicowcpr;
import 'games/xo/xo_phase.dart' as _iwqzgobx;
import 'rooms/created_room.dart' as _ivv9pe6y;
import 'rooms/player.dart' as _i3og85at;
import 'rooms/player_view.dart' as _itcqqvrb;
import 'rooms/room.dart' as _ix383f3m;
import 'rooms/room_changed.dart' as _i5mgfkom;
import 'rooms/room_error_code.dart' as _iju1rdg2;
import 'rooms/room_exception.dart' as _ivgvjqjf;
import 'rooms/room_status.dart' as _iq9fqyv5;
import 'rooms/room_view.dart' as _i46apeqh;
import 'rooms/round.dart' as _ikl14k3h;
import 'rooms/round_deadline.dart' as _ifxke7un;
export 'games/game_view.dart';
export 'games/npat/npat_answer_status.dart';
export 'games/npat/npat_answer_view.dart';
export 'games/npat/npat_answers.dart';
export 'games/npat/npat_category.dart';
export 'games/npat/npat_phase.dart';
export 'games/og/og_answer_view.dart';
export 'games/og/og_grade.dart';
export 'games/og/og_phase.dart';
export 'games/player_action.dart';
export 'games/xo/xo_phase.dart';
export 'rooms/created_room.dart';
export 'rooms/player.dart';
export 'rooms/player_view.dart';
export 'rooms/room.dart';
export 'rooms/room_changed.dart';
export 'rooms/room_error_code.dart';
export 'rooms/room_exception.dart';
export 'rooms/room_status.dart';
export 'rooms/room_view.dart';
export 'rooms/round.dart';
export 'rooms/round_deadline.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ia5qc9mn.NpatView>,
          _is.getType<_ia5qc9mn.OgView>,
          _is.getType<_ia5qc9mn.XoView>,
          _is.getType<_iicowcpr.FinishReview>,
          _is.getType<_in8jhgnd.NpatAnswerStatus>,
          _is.getType<_ilkwrw46.NpatAnswerView>,
          _is.getType<_iletvvfl.NpatAnswers>,
          _is.getType<_iz6qot24.NpatCategory>,
          _is.getType<_it2m4pyw.NpatPhase>,
          _is.getType<_iicowcpr.SubmitAnswers>,
          _is.getType<_iicowcpr.VoteAnswer>,
          _is.getType<_iicowcpr.FinishGrading>,
          _is.getType<_iicowcpr.GradeAnswer>,
          _is.getType<_isnp2p62.OgAnswerView>,
          _is.getType<_isao772d.OgGrade>,
          _is.getType<_i03kydhs.OgPhase>,
          _is.getType<_iicowcpr.PickLetter>,
          _is.getType<_iicowcpr.PlaceMark>,
          _is.getType<_iwqzgobx.XoPhase>,
          _is.getType<_ivv9pe6y.CreatedRoom>,
          _is.getType<_i3og85at.Player>,
          _is.getType<_itcqqvrb.PlayerView>,
          _is.getType<_ix383f3m.Room>,
          _is.getType<_i5mgfkom.RoomChanged>,
          _is.getType<_iju1rdg2.RoomErrorCode>,
          _is.getType<_ivgvjqjf.RoomException>,
          _is.getType<_iq9fqyv5.RoomStatus>,
          _is.getType<_i46apeqh.RoomView>,
          _is.getType<_ikl14k3h.Round>,
          _is.getType<_ifxke7un.RoundDeadline>,
          _is.getType<_ia5qc9mn.NpatView?>,
          _is.getType<_ia5qc9mn.OgView?>,
          _is.getType<_ia5qc9mn.XoView?>,
          _is.getType<_iicowcpr.FinishReview?>,
          _is.getType<_in8jhgnd.NpatAnswerStatus?>,
          _is.getType<_ilkwrw46.NpatAnswerView?>,
          _is.getType<_iletvvfl.NpatAnswers?>,
          _is.getType<_iz6qot24.NpatCategory?>,
          _is.getType<_it2m4pyw.NpatPhase?>,
          _is.getType<_iicowcpr.SubmitAnswers?>,
          _is.getType<_iicowcpr.VoteAnswer?>,
          _is.getType<_iicowcpr.FinishGrading?>,
          _is.getType<_iicowcpr.GradeAnswer?>,
          _is.getType<_isnp2p62.OgAnswerView?>,
          _is.getType<_isao772d.OgGrade?>,
          _is.getType<_i03kydhs.OgPhase?>,
          _is.getType<_iicowcpr.PickLetter?>,
          _is.getType<_iicowcpr.PlaceMark?>,
          _is.getType<_iwqzgobx.XoPhase?>,
          _is.getType<_ivv9pe6y.CreatedRoom?>,
          _is.getType<_i3og85at.Player?>,
          _is.getType<_itcqqvrb.PlayerView?>,
          _is.getType<_ix383f3m.Room?>,
          _is.getType<_i5mgfkom.RoomChanged?>,
          _is.getType<_iju1rdg2.RoomErrorCode?>,
          _is.getType<_ivgvjqjf.RoomException?>,
          _is.getType<_iq9fqyv5.RoomStatus?>,
          _is.getType<_i46apeqh.RoomView?>,
          _is.getType<_ikl14k3h.Round?>,
          _is.getType<_ifxke7un.RoundDeadline?>,
          _is.getType<List<_ilkwrw46.NpatAnswerView>>,
          _is.getType<List<String>>,
          _is.getType<Map<String, int>>,
          _is.getType<List<_isnp2p62.OgAnswerView>>,
          _is.getType<List<int>>,
          _is.getType<List<_itcqqvrb.PlayerView>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'NpatView',
          'OgView',
          'XoView',
          'FinishReview',
          'NpatAnswerStatus',
          'NpatAnswerView',
          'NpatAnswers',
          'NpatCategory',
          'NpatPhase',
          'SubmitAnswers',
          'VoteAnswer',
          'FinishGrading',
          'GradeAnswer',
          'OgAnswerView',
          'OgGrade',
          'OgPhase',
          'PickLetter',
          'PlaceMark',
          'XoPhase',
          'CreatedRoom',
          'Player',
          'PlayerView',
          'Room',
          'RoomChanged',
          'RoomErrorCode',
          'RoomException',
          'RoomStatus',
          'RoomView',
          'Round',
          'RoundDeadline',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'player',
      dartName: 'Player',
      schema: 'public',
      module: 'gwarere',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'character',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'ada\'',
        ),
        _isp.ColumnDefinition(
          name: 'score',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'player_fk_0',
          columns: ['roomId'],
          referenceTable: 'room',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'player_room_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'roomId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'room',
      dartName: 'Room',
      schema: 'public',
      module: 'gwarere',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'code',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'hostId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:RoomStatus',
        ),
        _isp.ColumnDefinition(
          name: 'gameId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'duplicatePoints',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'room_code_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'code',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'round',
      dartName: 'Round',
      schema: 'public',
      module: 'gwarere',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'roomId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'number',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stateJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'deadline',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'round_fk_0',
          columns: ['roomId'],
          referenceTable: 'room',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ia5qc9mn.NpatView) {
      return _ia5qc9mn.NpatView.fromJson(data) as T;
    }
    if (t == _ia5qc9mn.OgView) {
      return _ia5qc9mn.OgView.fromJson(data) as T;
    }
    if (t == _ia5qc9mn.XoView) {
      return _ia5qc9mn.XoView.fromJson(data) as T;
    }
    if (t == _iicowcpr.FinishReview) {
      return _iicowcpr.FinishReview.fromJson(data) as T;
    }
    if (t == _in8jhgnd.NpatAnswerStatus) {
      return _in8jhgnd.NpatAnswerStatus.fromJson(data) as T;
    }
    if (t == _ilkwrw46.NpatAnswerView) {
      return _ilkwrw46.NpatAnswerView.fromJson(data) as T;
    }
    if (t == _iletvvfl.NpatAnswers) {
      return _iletvvfl.NpatAnswers.fromJson(data) as T;
    }
    if (t == _iz6qot24.NpatCategory) {
      return _iz6qot24.NpatCategory.fromJson(data) as T;
    }
    if (t == _it2m4pyw.NpatPhase) {
      return _it2m4pyw.NpatPhase.fromJson(data) as T;
    }
    if (t == _iicowcpr.SubmitAnswers) {
      return _iicowcpr.SubmitAnswers.fromJson(data) as T;
    }
    if (t == _iicowcpr.VoteAnswer) {
      return _iicowcpr.VoteAnswer.fromJson(data) as T;
    }
    if (t == _iicowcpr.FinishGrading) {
      return _iicowcpr.FinishGrading.fromJson(data) as T;
    }
    if (t == _iicowcpr.GradeAnswer) {
      return _iicowcpr.GradeAnswer.fromJson(data) as T;
    }
    if (t == _isnp2p62.OgAnswerView) {
      return _isnp2p62.OgAnswerView.fromJson(data) as T;
    }
    if (t == _isao772d.OgGrade) {
      return _isao772d.OgGrade.fromJson(data) as T;
    }
    if (t == _i03kydhs.OgPhase) {
      return _i03kydhs.OgPhase.fromJson(data) as T;
    }
    if (t == _iicowcpr.PickLetter) {
      return _iicowcpr.PickLetter.fromJson(data) as T;
    }
    if (t == _iicowcpr.PlaceMark) {
      return _iicowcpr.PlaceMark.fromJson(data) as T;
    }
    if (t == _iwqzgobx.XoPhase) {
      return _iwqzgobx.XoPhase.fromJson(data) as T;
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
    if (t == _i5mgfkom.RoomChanged) {
      return _i5mgfkom.RoomChanged.fromJson(data) as T;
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
    if (t == _ifxke7un.RoundDeadline) {
      return _ifxke7un.RoundDeadline.fromJson(data) as T;
    }
    if (t == _is.getType<_ia5qc9mn.NpatView?>()) {
      return (data != null ? _ia5qc9mn.NpatView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia5qc9mn.OgView?>()) {
      return (data != null ? _ia5qc9mn.OgView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia5qc9mn.XoView?>()) {
      return (data != null ? _ia5qc9mn.XoView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iicowcpr.FinishReview?>()) {
      return (data != null ? _iicowcpr.FinishReview.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_in8jhgnd.NpatAnswerStatus?>()) {
      return (data != null ? _in8jhgnd.NpatAnswerStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ilkwrw46.NpatAnswerView?>()) {
      return (data != null ? _ilkwrw46.NpatAnswerView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iletvvfl.NpatAnswers?>()) {
      return (data != null ? _iletvvfl.NpatAnswers.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz6qot24.NpatCategory?>()) {
      return (data != null ? _iz6qot24.NpatCategory.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_it2m4pyw.NpatPhase?>()) {
      return (data != null ? _it2m4pyw.NpatPhase.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iicowcpr.SubmitAnswers?>()) {
      return (data != null ? _iicowcpr.SubmitAnswers.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iicowcpr.VoteAnswer?>()) {
      return (data != null ? _iicowcpr.VoteAnswer.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iicowcpr.FinishGrading?>()) {
      return (data != null ? _iicowcpr.FinishGrading.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iicowcpr.GradeAnswer?>()) {
      return (data != null ? _iicowcpr.GradeAnswer.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_isnp2p62.OgAnswerView?>()) {
      return (data != null ? _isnp2p62.OgAnswerView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_isao772d.OgGrade?>()) {
      return (data != null ? _isao772d.OgGrade.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i03kydhs.OgPhase?>()) {
      return (data != null ? _i03kydhs.OgPhase.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iicowcpr.PickLetter?>()) {
      return (data != null ? _iicowcpr.PickLetter.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iicowcpr.PlaceMark?>()) {
      return (data != null ? _iicowcpr.PlaceMark.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iwqzgobx.XoPhase?>()) {
      return (data != null ? _iwqzgobx.XoPhase.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivv9pe6y.CreatedRoom?>()) {
      return (data != null ? _ivv9pe6y.CreatedRoom.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i3og85at.Player?>()) {
      return (data != null ? _i3og85at.Player.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_itcqqvrb.PlayerView?>()) {
      return (data != null ? _itcqqvrb.PlayerView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ix383f3m.Room?>()) {
      return (data != null ? _ix383f3m.Room.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i5mgfkom.RoomChanged?>()) {
      return (data != null ? _i5mgfkom.RoomChanged.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iju1rdg2.RoomErrorCode?>()) {
      return (data != null ? _iju1rdg2.RoomErrorCode.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivgvjqjf.RoomException?>()) {
      return (data != null ? _ivgvjqjf.RoomException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iq9fqyv5.RoomStatus?>()) {
      return (data != null ? _iq9fqyv5.RoomStatus.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i46apeqh.RoomView?>()) {
      return (data != null ? _i46apeqh.RoomView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ikl14k3h.Round?>()) {
      return (data != null ? _ikl14k3h.Round.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ifxke7un.RoundDeadline?>()) {
      return (data != null ? _ifxke7un.RoundDeadline.fromJson(data) : null)
          as T;
    }
    if (t == List<_ilkwrw46.NpatAnswerView>) {
      return (data as List)
              .map((e) => deserialize<_ilkwrw46.NpatAnswerView>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == Map<String, int>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<int>(v)),
          )
          as T;
    }
    if (t == List<_isnp2p62.OgAnswerView>) {
      return (data as List)
              .map((e) => deserialize<_isnp2p62.OgAnswerView>(e))
              .toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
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
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ia5qc9mn.NpatView => 'NpatView',
      _ia5qc9mn.OgView => 'OgView',
      _ia5qc9mn.XoView => 'XoView',
      _iicowcpr.FinishReview => 'FinishReview',
      _in8jhgnd.NpatAnswerStatus => 'NpatAnswerStatus',
      _ilkwrw46.NpatAnswerView => 'NpatAnswerView',
      _iletvvfl.NpatAnswers => 'NpatAnswers',
      _iz6qot24.NpatCategory => 'NpatCategory',
      _it2m4pyw.NpatPhase => 'NpatPhase',
      _iicowcpr.SubmitAnswers => 'SubmitAnswers',
      _iicowcpr.VoteAnswer => 'VoteAnswer',
      _iicowcpr.FinishGrading => 'FinishGrading',
      _iicowcpr.GradeAnswer => 'GradeAnswer',
      _isnp2p62.OgAnswerView => 'OgAnswerView',
      _isao772d.OgGrade => 'OgGrade',
      _i03kydhs.OgPhase => 'OgPhase',
      _iicowcpr.PickLetter => 'PickLetter',
      _iicowcpr.PlaceMark => 'PlaceMark',
      _iwqzgobx.XoPhase => 'XoPhase',
      _ivv9pe6y.CreatedRoom => 'CreatedRoom',
      _i3og85at.Player => 'Player',
      _itcqqvrb.PlayerView => 'PlayerView',
      _ix383f3m.Room => 'Room',
      _i5mgfkom.RoomChanged => 'RoomChanged',
      _iju1rdg2.RoomErrorCode => 'RoomErrorCode',
      _ivgvjqjf.RoomException => 'RoomException',
      _iq9fqyv5.RoomStatus => 'RoomStatus',
      _i46apeqh.RoomView => 'RoomView',
      _ikl14k3h.Round => 'Round',
      _ifxke7un.RoundDeadline => 'RoundDeadline',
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
      case _ia5qc9mn.NpatView():
        return 'NpatView';
      case _ia5qc9mn.OgView():
        return 'OgView';
      case _ia5qc9mn.XoView():
        return 'XoView';
      case _iicowcpr.FinishReview():
        return 'FinishReview';
      case _in8jhgnd.NpatAnswerStatus():
        return 'NpatAnswerStatus';
      case _ilkwrw46.NpatAnswerView():
        return 'NpatAnswerView';
      case _iletvvfl.NpatAnswers():
        return 'NpatAnswers';
      case _iz6qot24.NpatCategory():
        return 'NpatCategory';
      case _it2m4pyw.NpatPhase():
        return 'NpatPhase';
      case _iicowcpr.SubmitAnswers():
        return 'SubmitAnswers';
      case _iicowcpr.VoteAnswer():
        return 'VoteAnswer';
      case _iicowcpr.FinishGrading():
        return 'FinishGrading';
      case _iicowcpr.GradeAnswer():
        return 'GradeAnswer';
      case _isnp2p62.OgAnswerView():
        return 'OgAnswerView';
      case _isao772d.OgGrade():
        return 'OgGrade';
      case _i03kydhs.OgPhase():
        return 'OgPhase';
      case _iicowcpr.PickLetter():
        return 'PickLetter';
      case _iicowcpr.PlaceMark():
        return 'PlaceMark';
      case _iwqzgobx.XoPhase():
        return 'XoPhase';
      case _ivv9pe6y.CreatedRoom():
        return 'CreatedRoom';
      case _i3og85at.Player():
        return 'Player';
      case _itcqqvrb.PlayerView():
        return 'PlayerView';
      case _ix383f3m.Room():
        return 'Room';
      case _i5mgfkom.RoomChanged():
        return 'RoomChanged';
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
      case _ifxke7un.RoundDeadline():
        return 'RoundDeadline';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'NpatView') {
      return deserialize<_ia5qc9mn.NpatView>(data['data']);
    }
    if (dataClassName == 'OgView') {
      return deserialize<_ia5qc9mn.OgView>(data['data']);
    }
    if (dataClassName == 'XoView') {
      return deserialize<_ia5qc9mn.XoView>(data['data']);
    }
    if (dataClassName == 'FinishReview') {
      return deserialize<_iicowcpr.FinishReview>(data['data']);
    }
    if (dataClassName == 'NpatAnswerStatus') {
      return deserialize<_in8jhgnd.NpatAnswerStatus>(data['data']);
    }
    if (dataClassName == 'NpatAnswerView') {
      return deserialize<_ilkwrw46.NpatAnswerView>(data['data']);
    }
    if (dataClassName == 'NpatAnswers') {
      return deserialize<_iletvvfl.NpatAnswers>(data['data']);
    }
    if (dataClassName == 'NpatCategory') {
      return deserialize<_iz6qot24.NpatCategory>(data['data']);
    }
    if (dataClassName == 'NpatPhase') {
      return deserialize<_it2m4pyw.NpatPhase>(data['data']);
    }
    if (dataClassName == 'SubmitAnswers') {
      return deserialize<_iicowcpr.SubmitAnswers>(data['data']);
    }
    if (dataClassName == 'VoteAnswer') {
      return deserialize<_iicowcpr.VoteAnswer>(data['data']);
    }
    if (dataClassName == 'FinishGrading') {
      return deserialize<_iicowcpr.FinishGrading>(data['data']);
    }
    if (dataClassName == 'GradeAnswer') {
      return deserialize<_iicowcpr.GradeAnswer>(data['data']);
    }
    if (dataClassName == 'OgAnswerView') {
      return deserialize<_isnp2p62.OgAnswerView>(data['data']);
    }
    if (dataClassName == 'OgGrade') {
      return deserialize<_isao772d.OgGrade>(data['data']);
    }
    if (dataClassName == 'OgPhase') {
      return deserialize<_i03kydhs.OgPhase>(data['data']);
    }
    if (dataClassName == 'PickLetter') {
      return deserialize<_iicowcpr.PickLetter>(data['data']);
    }
    if (dataClassName == 'PlaceMark') {
      return deserialize<_iicowcpr.PlaceMark>(data['data']);
    }
    if (dataClassName == 'XoPhase') {
      return deserialize<_iwqzgobx.XoPhase>(data['data']);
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
    if (dataClassName == 'RoomChanged') {
      return deserialize<_i5mgfkom.RoomChanged>(data['data']);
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
    if (dataClassName == 'RoundDeadline') {
      return deserialize<_ifxke7un.RoundDeadline>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('gwarere', this);
    _iacs.Protocol().registerHostProtocol('gwarere', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _i3og85at.Player:
        return _i3og85at.Player.t;
      case _ix383f3m.Room:
        return _ix383f3m.Room.t;
      case _ikl14k3h.Round:
        return _ikl14k3h.Round.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
