/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:serverpod/serverpod.dart' as _is;

/// One round of a game. Game state lives in [stateJson] so a new game needs
/// no new table.
abstract class Round implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Round._({
    this.id,
    required this.roomId,
    required this.number,
    required this.stateJson,
    this.deadline,
  });

  factory Round({
    int? id,
    required int roomId,
    required int number,
    required String stateJson,
    DateTime? deadline,
  }) = _RoundImpl;

  factory Round.fromJson(Map<String, dynamic> jsonSerialization) {
    return Round(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      number: jsonSerialization['number'] as int,
      stateJson: jsonSerialization['stateJson'] as String,
      deadline: jsonSerialization['deadline'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deadline']),
    );
  }

  static final t = RoundTable();

  static const db = RoundRepository._();

  @override
  int? id;

  int roomId;

  int number;

  String stateJson;

  DateTime? deadline;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Round]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Round copyWith({
    int? id,
    int? roomId,
    int? number,
    String? stateJson,
    DateTime? deadline = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Round',
      if (id != null) 'id': id,
      'roomId': roomId,
      'number': number,
      'stateJson': stateJson,
      if (deadline != null) 'deadline': deadline?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Round',
      if (id != null) 'id': id,
      'roomId': roomId,
      'number': number,
      'stateJson': stateJson,
      if (deadline != null) 'deadline': deadline?.toJson(),
    };
  }

  static RoundInclude include() {
    return RoundInclude._();
  }

  static RoundIncludeList includeList({
    _is.WhereExpressionBuilder<RoundTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    RoundInclude? include,
  }) {
    return RoundIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoundImpl extends Round {
  _RoundImpl({
    int? id,
    required int roomId,
    required int number,
    required String stateJson,
    DateTime? deadline,
  }) : super._(
         id: id,
         roomId: roomId,
         number: number,
         stateJson: stateJson,
         deadline: deadline,
       );

  /// Returns a shallow copy of this [Round]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Round copyWith({
    Object? id = _Undefined,
    int? roomId,
    int? number,
    String? stateJson,
    DateTime? deadline = const _is.$UndefinedDateTime(),
  }) {
    return Round(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      number: number ?? this.number,
      stateJson: stateJson ?? this.stateJson,
      deadline: deadline is _is.UndefinedSentinel ? this.deadline : deadline,
    );
  }
}

class RoundUpdateTable extends _is.UpdateTable<RoundTable> {
  RoundUpdateTable(super.table);

  _is.ColumnValue<int, int> roomId(int value) => _is.ColumnValue(
    table.roomId,
    value,
  );

  _is.ColumnValue<int, int> number(int value) => _is.ColumnValue(
    table.number,
    value,
  );

  _is.ColumnValue<String, String> stateJson(String value) => _is.ColumnValue(
    table.stateJson,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> deadline(DateTime? value) =>
      _is.ColumnValue(
        table.deadline,
        value,
      );
}

class RoundTable extends _is.Table<int?> {
  RoundTable({super.tableRelation}) : super(tableName: 'round') {
    updateTable = RoundUpdateTable(this);
    roomId = _is.ColumnInt(
      'roomId',
      this,
    );
    number = _is.ColumnInt(
      'number',
      this,
    );
    stateJson = _is.ColumnString(
      'stateJson',
      this,
    );
    deadline = _is.ColumnDateTime(
      'deadline',
      this,
    );
  }

  late final RoundUpdateTable updateTable;

  late final _is.ColumnInt roomId;

  late final _is.ColumnInt number;

  late final _is.ColumnString stateJson;

  late final _is.ColumnDateTime deadline;

  @override
  List<_is.Column> get columns => [
    id,
    roomId,
    number,
    stateJson,
    deadline,
  ];
}

class RoundInclude extends _is.IncludeObject {
  RoundInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Round.t;
}

class RoundIncludeList extends _is.IncludeList {
  RoundIncludeList._({
    _is.WhereExpressionBuilder<RoundTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Round.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Round.t;
}

class RoundRepository {
  const RoundRepository._();

  /// Returns a list of [Round]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<Round>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RoundTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Round>(
      where: where?.call(Round.t),
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Round]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `Round.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<Round>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RoundTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Round>(
      where: where?.call(Round.t),
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Round] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<Round?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RoundTable>? where,
    int? offset,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Round>(
      where: where?.call(Round.t),
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Round] by its [id] or null if no such row exists.
  Future<Round?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Round>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Round]s in the list and returns the inserted rows.
  ///
  /// The returned [Round]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> insert(
    _is.DatabaseSession session,
    List<Round> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Round>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Round] and returns the inserted row.
  ///
  /// The returned [Round] will have its `id` field set.
  Future<Round> insertRow(
    _is.DatabaseSession session,
    Round row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Round>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Round]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [Round]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> upsert(
    _is.DatabaseSession session,
    List<Round> rows, {
    required _is.ColumnSelections<RoundTable> conflictColumns,
    _is.ColumnSelections<RoundTable>? updateColumns,
    _is.WhereExpressionBuilder<RoundTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Round>(
      rows,
      conflictColumns: conflictColumns(Round.t),
      updateColumns: updateColumns?.call(Round.t),
      updateWhere: updateWhere?.call(Round.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Round] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [Round] will have its `id` field set.
  Future<Round?> upsertRow(
    _is.DatabaseSession session,
    Round row, {
    required _is.ColumnSelections<RoundTable> conflictColumns,
    _is.ColumnSelections<RoundTable>? updateColumns,
    _is.WhereExpressionBuilder<RoundTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Round>(
      row,
      conflictColumns: conflictColumns(Round.t),
      updateColumns: updateColumns?.call(Round.t),
      updateWhere: updateWhere?.call(Round.t),
      transaction: transaction,
    );
  }

  /// Updates all [Round]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> update(
    _is.DatabaseSession session,
    List<Round> rows, {
    _is.ColumnSelections<RoundTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Round>(
      rows,
      columns: columns?.call(Round.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Round]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Round> updateRow(
    _is.DatabaseSession session,
    Round row, {
    _is.ColumnSelections<RoundTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Round>(
      row,
      columns: columns?.call(Round.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Round] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Round?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<RoundUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Round>(
      id,
      columnValues: columnValues(Round.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Round]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<RoundUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<RoundTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Round>(
      columnValues: columnValues(Round.t.updateTable),
      where: where(Round.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Round]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> delete(
    _is.DatabaseSession session,
    List<Round> rows, {
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Round>(
      rows,
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Round].
  Future<Round> deleteRow(
    _is.DatabaseSession session,
    Round row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Round>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Round>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RoundTable> where,
    _is.OrderByBuilder<RoundTable>? orderBy,
    _is.OrderByListBuilder<RoundTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Round>(
      where: where(Round.t),
      orderBy: orderBy?.call(Round.t),
      orderByList: orderByList?.call(Round.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RoundTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Round>(
      where: where?.call(Round.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Round] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RoundTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Round>(
      where: where(Round.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
