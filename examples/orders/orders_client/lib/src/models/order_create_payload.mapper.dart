// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'order_create_payload.dart';

class OrderCreatePayloadMapper extends ClassMapperBase<OrderCreatePayload> {
  OrderCreatePayloadMapper._();

  static OrderCreatePayloadMapper? _instance;
  static OrderCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = OrderCreatePayloadMapper._());
      MapperContainer.globals.useAll([OptionMapper(), EnumValueMapper()]);
      OrderStatusMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'OrderCreatePayload';

  static String _$number(OrderCreatePayload v) => v.number;
  static const Field<OrderCreatePayload, String> _f$number = Field(
    'number',
    _$number,
  );
  static double _$total(OrderCreatePayload v) => v.total;
  static const Field<OrderCreatePayload, double> _f$total = Field(
    'total',
    _$total,
  );
  static int _$itemsCount(OrderCreatePayload v) => v.itemsCount;
  static const Field<OrderCreatePayload, int> _f$itemsCount = Field(
    'itemsCount',
    _$itemsCount,
  );
  static OrderStatus _$status(OrderCreatePayload v) => v.status;
  static const Field<OrderCreatePayload, OrderStatus> _f$status = Field(
    'status',
    _$status,
    hook: OwnEnumHook(OrderStatus.values, OrderStatusValues.valueOf),
  );
  static bool _$isPaid(OrderCreatePayload v) => v.isPaid;
  static const Field<OrderCreatePayload, bool> _f$isPaid = Field(
    'isPaid',
    _$isPaid,
    opt: true,
    def: false,
  );
  static List<EnumValue<OrderService>> _$services(OrderCreatePayload v) =>
      v.services;
  static const Field<OrderCreatePayload, List<EnumValue<OrderService>>>
  _f$services = Field(
    'services',
    _$services,
    opt: true,
    def: const [],
    hook: OwnEnumHook(OrderService.values, OrderServiceValues.valueOf),
  );
  static List<String> _$tags(OrderCreatePayload v) => v.tags;
  static const Field<OrderCreatePayload, List<String>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const [],
  );
  static Option<String> _$comment(OrderCreatePayload v) => v.comment;
  static const Field<OrderCreatePayload, Option<String>> _f$comment = Field(
    'comment',
    _$comment,
    opt: true,
    def: const Option.none(),
  );
  static Option<DateTime> _$deliverAt(OrderCreatePayload v) => v.deliverAt;
  static const Field<OrderCreatePayload, Option<DateTime>> _f$deliverAt = Field(
    'deliverAt',
    _$deliverAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<CustomerId> _$customer(OrderCreatePayload v) => v.customer;
  static const Field<OrderCreatePayload, Option<CustomerId>> _f$customer =
      Field('customer', _$customer, opt: true, def: const Option.none());

  @override
  final MappableFields<OrderCreatePayload> fields = const {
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
  static OrderCreatePayload _instantiate(DecodingData data) {
    return OrderCreatePayload(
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
}

mixin OrderCreatePayloadMappable {
  String toJson() {
    return OrderCreatePayloadMapper.ensureInitialized()
        .encodeJson<OrderCreatePayload>(this as OrderCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return OrderCreatePayloadMapper.ensureInitialized()
        .encodeMap<OrderCreatePayload>(this as OrderCreatePayload);
  }

  OrderCreatePayloadCopyWith<
    OrderCreatePayload,
    OrderCreatePayload,
    OrderCreatePayload
  >
  get copyWith =>
      _OrderCreatePayloadCopyWithImpl<OrderCreatePayload, OrderCreatePayload>(
        this as OrderCreatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return OrderCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as OrderCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return OrderCreatePayloadMapper.ensureInitialized().equalsValue(
      this as OrderCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return OrderCreatePayloadMapper.ensureInitialized().hashValue(
      this as OrderCreatePayload,
    );
  }
}

extension OrderCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, OrderCreatePayload, $Out> {
  OrderCreatePayloadCopyWith<$R, OrderCreatePayload, $Out>
  get $asOrderCreatePayload => $base.as(
    (v, t, t2) => _OrderCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class OrderCreatePayloadCopyWith<
  $R,
  $In extends OrderCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    EnumValue<OrderService>,
    ObjectCopyWith<$R, EnumValue<OrderService>, EnumValue<OrderService>>
  >
  get services;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  $R call({
    String? number,
    double? total,
    int? itemsCount,
    OrderStatus? status,
    bool? isPaid,
    List<EnumValue<OrderService>>? services,
    List<String>? tags,
    Option<String>? comment,
    Option<DateTime>? deliverAt,
    Option<CustomerId>? customer,
  });
  OrderCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _OrderCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, OrderCreatePayload, $Out>
    implements OrderCreatePayloadCopyWith<$R, OrderCreatePayload, $Out> {
  _OrderCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<OrderCreatePayload> $mapper =
      OrderCreatePayloadMapper.ensureInitialized();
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
    String? number,
    double? total,
    int? itemsCount,
    OrderStatus? status,
    bool? isPaid,
    List<EnumValue<OrderService>>? services,
    List<String>? tags,
    Option<String>? comment,
    Option<DateTime>? deliverAt,
    Option<CustomerId>? customer,
  }) => $apply(
    FieldCopyWithData({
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
  OrderCreatePayload $make(CopyWithData data) => OrderCreatePayload(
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
  OrderCreatePayloadCopyWith<$R2, OrderCreatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _OrderCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

