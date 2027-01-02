// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'order_document.dart';

class OrderDocumentMapper extends ClassMapperBase<OrderDocument> {
  OrderDocumentMapper._();

  static OrderDocumentMapper? _instance;
  static OrderDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = OrderDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper(), EnumValueMapper()]);
      OrderStatusMapper.ensureInitialized();
      CustomerDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'OrderDocument';

  static OrderId _$id(OrderDocument v) => v.id;
  static const Field<OrderDocument, OrderId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(OrderDocument v) => v.createdAt;
  static const Field<OrderDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(OrderDocument v) => v.updatedAt;
  static const Field<OrderDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$number(OrderDocument v) => v.number;
  static const Field<OrderDocument, String> _f$number = Field(
    'number',
    _$number,
  );
  static double _$total(OrderDocument v) => v.total;
  static const Field<OrderDocument, double> _f$total = Field('total', _$total);
  static int _$itemsCount(OrderDocument v) => v.itemsCount;
  static const Field<OrderDocument, int> _f$itemsCount = Field(
    'itemsCount',
    _$itemsCount,
  );
  static EnumValue<OrderStatus> _$status(OrderDocument v) => v.status;
  static const Field<OrderDocument, EnumValue<OrderStatus>> _f$status = Field(
    'status',
    _$status,
    hook: OwnEnumHook(OrderStatus.values, OrderStatusValues.valueOf),
  );
  static bool _$isPaid(OrderDocument v) => v.isPaid;
  static const Field<OrderDocument, bool> _f$isPaid = Field(
    'isPaid',
    _$isPaid,
    opt: true,
    def: false,
  );
  static List<EnumValue<OrderService>> _$services(OrderDocument v) =>
      v.services;
  static const Field<OrderDocument, List<EnumValue<OrderService>>> _f$services =
      Field(
        'services',
        _$services,
        opt: true,
        def: const [],
        hook: OwnEnumHook(OrderService.values, OrderServiceValues.valueOf),
      );
  static List<String> _$tags(OrderDocument v) => v.tags;
  static const Field<OrderDocument, List<String>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const [],
  );
  static Option<String> _$comment(OrderDocument v) => v.comment;
  static const Field<OrderDocument, Option<String>> _f$comment = Field(
    'comment',
    _$comment,
    opt: true,
    def: const Option.none(),
  );
  static Option<DateTime> _$deliverAt(OrderDocument v) => v.deliverAt;
  static const Field<OrderDocument, Option<DateTime>> _f$deliverAt = Field(
    'deliverAt',
    _$deliverAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<CustomerDocument> _$customer(OrderDocument v) => v.customer;
  static const Field<OrderDocument, Option<CustomerDocument>> _f$customer =
      Field('customer', _$customer, opt: true, def: const Option.none());

  @override
  final MappableFields<OrderDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #number: _f$number,
    #total: _f$total,
    #itemsCount: _f$itemsCount,
    #status: _f$status,
    #isPaid: _f$isPaid,
    #services: _f$services,
    #tags: _f$tags,
    #comment: _f$comment,
    #deliverAt: _f$deliverAt,
    #customer: _f$customer,
  };

  @override
  final MappingHook hook = const OptionHook();
  static OrderDocument _instantiate(DecodingData data) {
    return OrderDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      number: data.dec(_f$number),
      total: data.dec(_f$total),
      itemsCount: data.dec(_f$itemsCount),
      status: data.dec(_f$status),
      isPaid: data.dec(_f$isPaid),
      services: data.dec(_f$services),
      tags: data.dec(_f$tags),
      comment: data.dec(_f$comment),
      deliverAt: data.dec(_f$deliverAt),
      customer: data.dec(_f$customer),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static OrderDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<OrderDocument>(map);
  }

  static OrderDocument fromJson(String json) {
    return ensureInitialized().decodeJson<OrderDocument>(json);
  }
}

mixin OrderDocumentMappable {
  String toJson() {
    return OrderDocumentMapper.ensureInitialized().encodeJson<OrderDocument>(
      this as OrderDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return OrderDocumentMapper.ensureInitialized().encodeMap<OrderDocument>(
      this as OrderDocument,
    );
  }

  OrderDocumentCopyWith<OrderDocument, OrderDocument, OrderDocument>
  get copyWith => _OrderDocumentCopyWithImpl<OrderDocument, OrderDocument>(
    this as OrderDocument,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return OrderDocumentMapper.ensureInitialized().stringifyValue(
      this as OrderDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return OrderDocumentMapper.ensureInitialized().equalsValue(
      this as OrderDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return OrderDocumentMapper.ensureInitialized().hashValue(
      this as OrderDocument,
    );
  }
}

extension OrderDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, OrderDocument, $Out> {
  OrderDocumentCopyWith<$R, OrderDocument, $Out> get $asOrderDocument =>
      $base.as((v, t, t2) => _OrderDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class OrderDocumentCopyWith<$R, $In extends OrderDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    EnumValue<OrderService>,
    ObjectCopyWith<$R, EnumValue<OrderService>, EnumValue<OrderService>>
  >
  get services;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  $R call({
    OrderId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? number,
    double? total,
    int? itemsCount,
    EnumValue<OrderStatus>? status,
    bool? isPaid,
    List<EnumValue<OrderService>>? services,
    List<String>? tags,
    Option<String>? comment,
    Option<DateTime>? deliverAt,
    Option<CustomerDocument>? customer,
  });
  OrderDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _OrderDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, OrderDocument, $Out>
    implements OrderDocumentCopyWith<$R, OrderDocument, $Out> {
  _OrderDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<OrderDocument> $mapper =
      OrderDocumentMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    EnumValue<OrderService>,
    ObjectCopyWith<$R, EnumValue<OrderService>, EnumValue<OrderService>>
  >
  get services => ListCopyWith(
    $value.services,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(services: v),
  );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags =>
      ListCopyWith(
        $value.tags,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(tags: v),
      );
  @override
  $R call({
    OrderId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? number,
    double? total,
    int? itemsCount,
    EnumValue<OrderStatus>? status,
    bool? isPaid,
    List<EnumValue<OrderService>>? services,
    List<String>? tags,
    Option<String>? comment,
    Option<DateTime>? deliverAt,
    Option<CustomerDocument>? customer,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (number != null) #number: number,
      if (total != null) #total: total,
      if (itemsCount != null) #itemsCount: itemsCount,
      if (status != null) #status: status,
      if (isPaid != null) #isPaid: isPaid,
      if (services != null) #services: services,
      if (tags != null) #tags: tags,
      if (comment != null) #comment: comment,
      if (deliverAt != null) #deliverAt: deliverAt,
      if (customer != null) #customer: customer,
    }),
  );
  @override
  OrderDocument $make(CopyWithData data) => OrderDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    number: data.get(#number, or: $value.number),
    total: data.get(#total, or: $value.total),
    itemsCount: data.get(#itemsCount, or: $value.itemsCount),
    status: data.get(#status, or: $value.status),
    isPaid: data.get(#isPaid, or: $value.isPaid),
    services: data.get(#services, or: $value.services),
    tags: data.get(#tags, or: $value.tags),
    comment: data.get(#comment, or: $value.comment),
    deliverAt: data.get(#deliverAt, or: $value.deliverAt),
    customer: data.get(#customer, or: $value.customer),
  );

  @override
  OrderDocumentCopyWith<$R2, OrderDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _OrderDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

