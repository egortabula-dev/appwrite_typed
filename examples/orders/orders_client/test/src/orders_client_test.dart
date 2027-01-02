import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orders_client/orders_client.dart';
import 'package:orders_domain/orders_domain.dart';

class _MockTablesDB extends Mock implements TablesDB {}

Map<String, dynamic> _orderMap({
  String id = 'order-1',
  Object? status = 'placed',
  Object? customer,
  List<String> services = const ['gift-wrap'],
}) => {
  r'$id': id,
  r'$sequence': '1',
  r'$tableId': 'orders',
  r'$databaseId': 'db',
  r'$createdAt': '2026-11-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-11-02T10:00:00.000+00:00',
  r'$permissions': <String>[],
  'number': 'A-100',
  'total': 1500.5,
  'itemsCount': 3,
  'status': status,
  'isPaid': true,
  'services': services,
  'tags': ['gift'],
  'comment': null,
  'deliverAt': '2026-11-20T09:00:00.000+00:00',
  'customer': customer,
};

const _customerMap = <String, dynamic>{
  r'$id': 'customer-1',
  r'$createdAt': '2026-10-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-10-01T10:00:00.000+00:00',
  'name': 'Ada',
  'email': 'ada@example.com',
};

void main() {
  late _MockTablesDB tablesDB;
  late OrdersClient client;

  setUp(() {
    tablesDB = _MockTablesDB();
    client = OrdersClient(tablesDB: tablesDB, databaseId: 'db');
  });

  group('one order by its number', () {
    /// The filters of each read, in order.
    late List<String> asked;

    /// Answers the reads with [reads] in turn.
    void serve(List<List<Row>> reads) {
      asked = [];
      when(
        () => tablesDB.listRows(
          databaseId: 'db',
          tableId: 'orders',
          queries: any(named: 'queries'),
          total: false,
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer((invocation) async {
        final queries = invocation.namedArguments[#queries] as List<String>;
        expect(queries, contains(Query.limit(1)));
        asked.add(queries.firstWhere((query) => query.contains('"equal"')));
        return RowList(total: 0, rows: reads.removeAt(0));
      });
    }

    /// Answers a create with [result]: a row, or an error to throw.
    void onCreate(Object result) {
      when(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer(
        (_) async => result is Row ? result : throw result as Exception,
      );
    }

    final order = Row.fromMap(_orderMap());
    final broken = Row.fromMap({..._orderMap(), 'total': null});
    final taken = AppwriteException(
      'Unique.',
      409,
      'row_unique_constraint_violation',
    );
    const payload = OrderCreatePayload(
      number: 'A-100',
      total: 1,
      itemsCount: 1,
      status: OrderStatus.draft,
    );

    Future<Either<GetOrCreateOrderException, OrderDocument>> getOrPlace() =>
        client.getOrPlaceOrder(payload: payload, ownerId: 'user-1').run();

    test('is read as Some, or None when there is none', () async {
      serve([
        [order],
        [],
      ]);

      final found = await client.getOrderByNumber(number: 'A-100').run();
      final none = await client.getOrderByNumber(number: 'A-100').run();

      expect(
        found.map((order) => order.map((value) => value.id)),
        const Right<GetOrdersException, Option<OrderId>>(
          Some(OrderId('order-1')),
        ),
      );
      expect(
        none,
        const Right<GetOrdersException, Option<OrderDocument>>(None()),
      );
      expect(asked.first, Query.equal('number', 'A-100'));
    });

    test('that does not decode is a failure and not None', () async {
      serve([
        [broken],
      ]);

      final result = await client.getOrderByNumber(number: 'A-100').run();

      expect(result.getLeft().toNullable(), isA<GetOrdersMalformedRow>());
    });

    test('is not created when it is there', () async {
      serve([
        [order],
      ]);

      final result = await getOrPlace();

      // The order of the server, not the one of the payload.
      expect(result.map((order) => order.total).toNullable(), 1500.5);
      verifyNever(
        () => tablesDB.createRow(
          databaseId: any(named: 'databaseId'),
          tableId: any(named: 'tableId'),
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      );
    });

    test('is created with the permissions of the spec when there is '
        'none', () async {
      serve([[]]);
      onCreate(order);

      final result = await getOrPlace();

      expect(result.isRight(), isTrue);
      final permissions = verify(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: any(named: 'rowId'),
          data: payload.toData(),
          permissions: captureAny(named: 'permissions'),
        ),
      ).captured.single;
      expect(permissions, RowPermissions.usersRead(ownerId: 'user-1'));
    });

    test('is read when another device created it in between', () async {
      serve([
        [],
        [order],
      ]);
      onCreate(taken);

      final result = await getOrPlace();

      expect(
        result.map((order) => order.id).toNullable(),
        const OrderId('order-1'),
      );
      expect(asked, hasLength(2));
    });

    group('with an id made on the device', () {
      const id = OrderId('order-1');

      /// Answers the reads with [answers] in turn: rows, or errors to throw.
      void onGet(List<Object> answers) {
        when(
          () => tablesDB.getRow(
            databaseId: 'db',
            tableId: 'orders',
            rowId: 'order-1',
            queries: any(named: 'queries'),
          ),
        ).thenAnswer((_) async {
          final answer = answers.removeAt(0);
          return answer is Row ? answer : throw answer as Exception;
        });
      }

      final absent = AppwriteException('No row.', 404, 'row_not_found');

      Future<Either<GetOrCreateOrderException, OrderDocument>> send() => client
          .getOrSendOrder(orderId: id, payload: payload, ownerId: 'user-1')
          .run();

      test('is read when it is there', () async {
        onGet([order]);

        expect((await send()).toNullable()?.total, 1500.5);
      });

      test('is created with this id when there is none', () async {
        onGet([absent]);
        onCreate(order);

        expect((await send()).isRight(), isTrue);
        verify(
          () => tablesDB.createRow(
            databaseId: 'db',
            tableId: 'orders',
            rowId: 'order-1',
            data: payload.toData(),
            permissions: any(named: 'permissions'),
          ),
        ).called(1);
      });

      test('is read when the id was taken in between', () async {
        onGet([absent, order]);
        onCreate(AppwriteException('Taken.', 409, 'row_already_exists'));

        expect((await send()).toNullable()?.id, id);
      });

      test('is not created when the table is not there', () async {
        onGet([AppwriteException('No table.', 404, 'table_not_found')]);

        expect(
          (await send()).getLeft().toNullable(),
          isA<GetOrCreateOrderUnexpected>(),
        );
      });
    });

    test('keeps the violation when the order cannot be read', () async {
      serve([[], []]);
      onCreate(taken);

      final result = await getOrPlace();

      expect(
        result.getLeft().toNullable(),
        isA<GetOrCreateOrderUniqueViolation>(),
      );
    });
  });

  group('getOrder', () {
    void stub(Object result) {
      final call = when(
        () => tablesDB.getRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
          queries: any(named: 'queries'),
        ),
      );
      if (result is Row) {
        call.thenAnswer((_) async => result);
      } else {
        call.thenThrow(result);
      }
    }

    test('decodes columns, system fields and the related row', () async {
      // Arrange
      stub(Row.fromMap(_orderMap(customer: _customerMap)));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      final order = result.getOrElse((l) => fail('unexpected $l'));
      expect(order.id, const OrderId('order-1'));
      expect(order.createdAt, DateTime.utc(2026, 11, 1, 10));
      expect(order.number, 'A-100');
      expect(order.total, 1500.5);
      expect(order.itemsCount, 3);
      expect(order.status, const KnownValue(OrderStatus.placed));
      expect(order.isPaid, isTrue);
      expect(order.tags, ['gift']);
      expect(order.comment, const Option<String>.none());
      expect(order.deliverAt, Option.of(DateTime.utc(2026, 11, 20, 9)));
      expect(
        order.customer.map((c) => (c.id, c.name, c.email)),
        const Option.of((
          CustomerId('customer-1'),
          'Ada',
          Option.of('ada@example.com'),
        )),
      );
    });

    test('asks the server to load the related row', () async {
      // Arrange
      stub(Row.fromMap(_orderMap()));

      // Act
      await client.getOrder(orderId: const OrderId('order-1')).run();

      // Assert
      final queries =
          verify(
                () => tablesDB.getRow(
                  databaseId: 'db',
                  tableId: 'orders',
                  rowId: 'order-1',
                  queries: captureAny(named: 'queries'),
                ),
              ).captured.single
              as List<String>;
      expect(queries, [
        Query.select(['*', 'customer.*']),
      ]);
    });

    test('returns GetOrderNotFound on 404', () async {
      // Arrange
      stub(AppwriteException('', 404, 'row_not_found'));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<GetOrderNotFound>());
    });

    test('returns GetOrderForbidden on 401', () async {
      // Arrange
      stub(AppwriteException('', 401));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<GetOrderForbidden>());
    });

    test('reads a status added to the server after the package was '
        'generated', () async {
      // Arrange
      stub(Row.fromMap(_orderMap(status: 'refunded')));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(
        result.toNullable()?.status,
        const UnknownValue<OrderStatus>('refunded'),
      );
    });

    test('returns GetOrderMalformedRow when the schema drifted', () async {
      // Arrange: a status that is not text contradicts the schema.
      stub(Row.fromMap(_orderMap(status: 5)));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<GetOrderMalformedRow>().having(
          (e) => e.failure.itemId,
          'itemId',
          'order-1',
        ),
      );
    });

    test('returns GetOrderUnexpected on an unknown error', () async {
      // Arrange
      stub(Exception('boom'));

      // Act
      final result = await client
          .getOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      final exception = result.getLeft().toNullable();
      expect(exception, isA<GetOrderUnexpected>());
      expect(exception.toString(), contains('GetOrderUnexpected'));
    });
  });

  group('getOrders', () {
    List<String> capturedQueries() =>
        verify(
              () => tablesDB.listRows(
                databaseId: 'db',
                tableId: 'orders',
                queries: captureAny(named: 'queries'),
                total: any(named: 'total'),
              ),
            ).captured.single
            as List<String>;

    void stubRows(List<Map<String, dynamic>> rows, {int? total}) =>
        when(
          () => tablesDB.listRows(
            databaseId: 'db',
            tableId: 'orders',
            queries: any(named: 'queries'),
            total: any(named: 'total'),
          ),
        ).thenAnswer(
          (_) async => RowList(
            total: total ?? rows.length,
            rows: rows.map(Row.fromMap).toList(),
          ),
        );

    test('keeps good rows and reports the broken ones', () async {
      // Arrange
      stubRows([
        _orderMap(),
        // Not text, so not a value of the enum at all: the row is broken. A
        // status the package does not know would be read as unknown.
        _orderMap(id: 'order-2', status: 5),
      ], total: 40);

      // Act
      final result = await client.getOrders().run();

      // Assert
      final page = result.getOrElse((l) => fail('unexpected $l'));
      expect(page.items.map((o) => o.id), [const OrderId('order-1')]);
      expect(page.failures.map((f) => f.itemId), ['order-2']);
      expect(page.total, const Option.of(40));
      expect(page.isComplete, isFalse);
    });

    test('translates typed filters, sorting and paging to queries', () async {
      // Arrange
      stubRows([]);

      // Act
      await client
          .getOrders(
            where: [
              OrderFields.status.isIn([OrderStatus.placed, OrderStatus.draft]),
              OrderFields.total.greaterThan(1000),
              OrderFields.deliverAt.lessThan(DateTime.utc(2026, 12)),
              OrderFields.tags.contains('gift'),
              OrderFields.customer.where(CustomerFields.name.startsWith('A')),
              Filter.or([
                OrderFields.comment.isNull(),
                OrderFields.number.equal('A-100'),
              ]),
            ],
            orderBy: [OrderFields.createdAt.desc],
            limit: 10,
            cursorAfter: const Option.of(OrderId('order-9')),
          )
          .run();

      // Assert
      expect(capturedQueries(), [
        Query.select(['*', 'customer.*']),
        Query.equal('status', ['placed', 'draft']),
        Query.greaterThan('total', 1000.0),
        Query.lessThan('deliverAt', '2026-12-01T00:00:00.000+00:00'),
        Query.containsAny('tags', ['gift']),
        Query.startsWith('customer.name', 'A'),
        Query.or([Query.isNull('comment'), Query.equal('number', 'A-100')]),
        Query.orderDesc(r'$createdAt'),
        Query.limit(10),
        Query.cursorAfter('order-9'),
      ]);
    });

    test('getUnpaidOrdersByCustomer builds its fixed query', () async {
      // Arrange
      stubRows([]);

      // Act
      await client
          .getUnpaidOrdersByCustomer(
            customerId: const CustomerId('customer-1'),
          )
          .run();

      // Assert
      expect(capturedQueries(), [
        Query.select(['*', 'customer.*']),
        Query.equal('isPaid', false),
        Query.equal(r'customer.$id', 'customer-1'),
        Query.orderAsc('deliverAt'),
        Query.limit(25),
      ]);
    });

    test('returns GetOrdersRejected on 400', () async {
      // Arrange
      when(
        () => tablesDB.listRows(
          databaseId: 'db',
          tableId: 'orders',
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenThrow(AppwriteException('Index not found', 400));

      // Act
      final result = await client.getOrders().run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<GetOrdersRejected>().having(
          (e) => e.message,
          'message',
          const Option.of('Index not found'),
        ),
      );
    });
  });

  group('an array of an enum', () {
    // `drone` was added to the server after this package was generated.
    final row = Row.fromMap(_orderMap(services: ['express', 'drone']));

    test('is read with the values this build does not know, and written '
        'back without losing them', () async {
      // Arrange
      when(
        () => tablesDB.getRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer((_) async => row);

      // Act
      final order =
          (await client.getOrder(orderId: const OrderId('order-1')).run())
              .getOrElse((l) => fail('unexpected $l'));

      // Assert
      expect(order.services, const [
        KnownValue(OrderService.express),
        UnknownValue<OrderService>('drone'),
      ]);
      expect(
        OrderUpdatePayload(
          services: Some([
            ...order.services,
            const KnownValue(OrderService.wrapping),
          ]),
        ).toData(),
        {
          'services': ['express', 'drone', 'gift-wrap'],
        },
      );
    });

    test('is filtered by the values the server keeps', () async {
      // Arrange
      when(
        () => tablesDB.listRows(
          databaseId: 'db',
          tableId: 'orders',
          queries: any(named: 'queries'),
          total: any(named: 'total'),
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer((_) async => RowList(total: 1, rows: [row]));

      // Act
      await client.getExpressOrders().run();

      // Assert
      final queries = verify(
        () => tablesDB.listRows(
          databaseId: 'db',
          tableId: 'orders',
          queries: captureAny(named: 'queries'),
          total: any(named: 'total'),
          ttl: any(named: 'ttl'),
        ),
      ).captured.single;
      expect(
        queries,
        containsAll([
          Query.containsAny('services', ['express']),
          Query.notContains('services', 'gift-wrap'),
        ]),
      );
    });
  });

  // OrderStatus has `@MappableEnum`, and OrderService has not.
  group('an enum with a mapper of the application', () {
    setUp(OrderStatusMapper.ensureInitialized);

    test('is read and written with the values of the server', () {
      final order = OrderDocument.fromMap(_orderMap(status: 'shipped'));

      expect(order.status, const KnownValue(OrderStatus.shipped));
      expect(order.toMap()['status'], 'shipped');
      expect(
        OrderDocument.fromMap(_orderMap(status: 'sent')).status,
        const UnknownValue<OrderStatus>('sent'),
      );
      expect(
        const OrderUpdatePayload(
          status: Option.of(OrderStatus.shipped),
        ).toMap(),
        {'status': 'shipped'},
      );
    });

    test('keeps the values of the application outside the client', () {
      expect(OrderStatus.shipped.toValue(), 'sent');
      expect(OrderStatusMapper.fromValue('sent'), OrderStatus.shipped);
    });
  });

  group('error classification', () {
    AppwriteException error(int code, String type) =>
        AppwriteException('', code, type);
    const stack = StackTrace.empty;

    test('a 404 that is not about the row is not NotFound', () {
      expect(
        GetOrderException.fromError(error(404, 'table_not_found'), stack),
        isA<GetOrderUnexpected>(),
      );
      expect(
        UpdateOrderException.fromError(error(404, 'database_not_found'), stack),
        isA<UpdateOrderUnexpected>(),
      );
      expect(
        DeleteOrderException.fromError(error(404, 'row_not_found'), stack),
        isA<DeleteOrderNotFound>(),
      );
    });

    test('409 is split by its cause', () {
      expect(
        CreateOrderException.fromError(error(409, 'row_already_exists'), stack),
        isA<CreateOrderAlreadyExists>(),
      );
      expect(
        CreateOrderException.fromError(
          error(409, 'row_unique_constraint_violation'),
          stack,
        ),
        isA<CreateOrderUniqueViolation>(),
      );
      expect(
        UpdateOrderException.fromError(
          error(409, 'row_unique_constraint_violation'),
          stack,
        ),
        isA<UpdateOrderUniqueViolation>(),
      );
      expect(
        UpdateOrderException.fromError(
          error(409, 'row_update_conflict'),
          stack,
        ),
        isA<UpdateOrderConflict>(),
      );
    });

    test('a restricted delete is not a permission error', () {
      expect(
        DeleteOrderException.fromError(
          error(403, 'row_delete_restricted'),
          stack,
        ),
        isA<DeleteOrderRestricted>(),
      );
      expect(
        DeleteOrderException.fromError(error(403, 'user_blocked'), stack),
        isA<DeleteOrderForbidden>(),
      );
    });

    test('a dead cursor is told apart from a rejected query', () {
      expect(
        GetOrdersException.fromError(
          error(400, 'general_cursor_not_found'),
          stack,
        ),
        isA<GetOrdersCursorNotFound>(),
      );
      expect(
        GetOrdersException.fromError(
          error(400, 'general_query_invalid'),
          stack,
        ),
        isA<GetOrdersRejected>(),
      );
    });

    test('429 is RateLimited in every method', () {
      final e = error(429, 'general_rate_limit_exceeded');
      expect(
        GetOrderException.fromError(e, stack),
        isA<GetOrderRateLimited>(),
      );
      expect(
        GetOrdersException.fromError(e, stack),
        isA<GetOrdersRateLimited>(),
      );
      expect(
        CreateOrderException.fromError(e, stack),
        isA<CreateOrderRateLimited>(),
      );
      expect(
        UpdateOrderException.fromError(e, stack),
        isA<UpdateOrderRateLimited>(),
      );
      expect(
        DeleteOrderException.fromError(e, stack),
        isA<DeleteOrderRateLimited>(),
      );
    });

    test('what means the same in every method is told apart from the '
        'method', () {
      // Arrange
      final bug = StateError('bug');
      final classifiers = <Exception Function(Object, StackTrace)>[
        GetOrderException.fromError,
        GetOrdersException.fromError,
        CreateOrderException.fromError,
        UpdateOrderException.fromError,
        DeleteOrderException.fromError,
      ];

      for (final classify in classifiers) {
        // Act
        final offline = classify(
          AppwriteException('SocketException: Connection refused'),
          stack,
        );
        final forbidden = classify(error(403, 'user_unauthorized'), stack);
        final limited = classify(
          error(429, 'general_rate_limit_exceeded'),
          stack,
        );
        final down = classify(
          AppwriteException('Server Error', 500, 'general_unknown', '{}'),
          stack,
        );
        final madeBySdk = classify(error(500, ''), stack);
        final unknown = classify(bug, stack);

        // Assert
        expect(offline, isA<NoConnectionFailure>());
        expect(forbidden, isA<ForbiddenFailure>());
        expect(limited, isA<RateLimitedFailure>());
        expect(
          down,
          isA<ServerErrorFailure>().having(
            (it) => it.statusCode,
            'statusCode',
            500,
          ),
        );
        expect(madeBySdk, isA<UnexpectedFailure>());
        expect(
          unknown,
          isA<UnexpectedFailure>().having((it) => it.error, 'error', same(bug)),
        );
      }
    });

    test('a variant written as text names itself and what it carries', () {
      expect(
        '${const GetOrderServerError(503)}',
        'GetOrderServerError(statusCode: 503)',
      );
      expect('${const GetOrderTimedOut()}', 'GetOrderTimedOut()');
      expect(const GetOrderTimedOut(), isA<TimedOutFailure>());
    });

    test('a row that did not decode says which one', () {
      // Arrange
      final failure = MappingFailure(
        itemId: 'order-1',
        error: StateError('bug'),
        stackTrace: stack,
      );

      // Assert
      expect(
        GetOrderMalformedRow(failure),
        isA<MalformedFailure>().having(
          (it) => it.failure.itemId,
          'itemId',
          'order-1',
        ),
      );
    });
  });

  group('query operators', () {
    test('cover the official filters for scalar and array columns', () {
      expect(
        [
          OrderFields.number.notStartsWith('A'),
          OrderFields.number.notEndsWith('0'),
          OrderFields.number.notContains('X'),
          OrderFields.number.regex('^A-'),
          OrderFields.comment.notSearch('late'),
          OrderFields.total.notBetween(10, 20),
          OrderFields.tags.notContains('gift'),
          OrderFields.tags.containsAll(['a', 'b']),
        ].map((f) => f.toQuery().toNullable()),
        [
          Query.notStartsWith('number', 'A'),
          Query.notEndsWith('number', '0'),
          Query.notContains('number', 'X'),
          Query.regex('number', '^A-'),
          Query.notSearch('comment', 'late'),
          Query.notBetween('total', 10.0, 20.0),
          Query.notContains('tags', 'gift'),
          Query.containsAll('tags', ['a', 'b']),
        ],
      );
      expect(Sort<OrderDocument>.random().toQuery(), Query.orderRandom());
    });
  });

  group('createOrder', () {
    const payload = OrderCreatePayload(
      number: 'A-100',
      total: 1500.5,
      itemsCount: 3,
      status: OrderStatus.placed,
      customer: Option.of(CustomerId('customer-1')),
    );

    test('sends typed data and returns the created order', () async {
      // Arrange
      when(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => Row.fromMap(_orderMap()));

      // Act
      final result = await client
          .createOrder(
            payload: payload,
            ownerId: 'user-1',
            orderId: const Option.of(OrderId('order-1')),
          )
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isNull);
      final data =
          verify(
                () => tablesDB.createRow(
                  databaseId: 'db',
                  tableId: 'orders',
                  rowId: 'order-1',
                  data: captureAny(named: 'data'),
                  // The permissions come from the policy of the spec.
                  permissions: RowPermissions.usersRead(ownerId: 'user-1'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(data, {
        'number': 'A-100',
        'total': 1500.5,
        'itemsCount': 3,
        'status': 'placed',
        'isPaid': false,
        'services': <String>[],
        'tags': <String>[],
        'customer': 'customer-1',
      });
    });

    test('generates a new id on every run', () async {
      // Arrange
      when(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => Row.fromMap(_orderMap()));
      final task = client.createOrder(payload: payload, ownerId: 'user-1');

      // Act
      await task.run();
      await task.run();

      // Assert
      final ids = verify(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: captureAny(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).captured;
      expect(ids.toSet(), hasLength(2));
    });

    test('returns CreateOrderAlreadyExists on 409', () async {
      // Arrange
      when(
        () => tablesDB.createRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenThrow(AppwriteException('', 409, 'row_already_exists'));

      // Act
      final result = await client
          .createOrder(payload: payload, ownerId: 'user-1')
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<CreateOrderAlreadyExists>());
    });

    test('payloads with equal fields are equal', () {
      expect(payload, payload.copyWith());
    });
  });

  group('updateOrder', () {
    test('sends only the changed columns and clears optional ones', () async {
      // Arrange
      when(
        () => tablesDB.updateRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => Row.fromMap(_orderMap()));

      // Act
      final result = await client
          .updateOrder(
            orderId: const OrderId('order-1'),
            payload: const OrderUpdatePayload(
              status: Option.of(OrderStatus.shipped),
              comment: Option.of(Option.none()),
            ),
          )
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isNull);
      final data =
          verify(
                () => tablesDB.updateRow(
                  databaseId: 'db',
                  tableId: 'orders',
                  rowId: 'order-1',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(data, {'status': 'shipped', 'comment': null});
    });

    test('rejects an empty payload before any request', () async {
      // Act
      final result = await client
          .updateOrder(
            orderId: const OrderId('order-1'),
            payload: const OrderUpdatePayload(),
          )
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<UpdateOrderNothingToUpdate>());
      verifyZeroInteractions(tablesDB);
    });
  });

  group('deleteOrder', () {
    test('returns unit on success', () async {
      // Arrange
      when(
        () => tablesDB.deleteRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
        ),
      ).thenAnswer((_) async {});

      // Act
      final result = await client
          .deleteOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(result, const Right<DeleteOrderException, Unit>(unit));
    });

    test('returns DeleteOrderNotFound on 404', () async {
      // Arrange
      when(
        () => tablesDB.deleteRow(
          databaseId: 'db',
          tableId: 'orders',
          rowId: 'order-1',
        ),
      ).thenThrow(AppwriteException('', 404, 'row_not_found'));

      // Act
      final result = await client
          .deleteOrder(orderId: const OrderId('order-1'))
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<DeleteOrderNotFound>());
    });
  });
}
