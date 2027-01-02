// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'order_update_payload.dart';

class OrderUpdatePayloadMapper extends ClassMapperBase<OrderUpdatePayload> {
  OrderUpdatePayloadMapper._();

  static OrderUpdatePayloadMapper? _instance;
  static OrderUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = OrderUpdatePayloadMapper._());
      MapperContainer.globals.useAll([OptionMapper(), EnumValueMapper()]);
      OrderStatusMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'OrderUpdatePayload';

  static Option<String> _$number(OrderUpdatePayload v) => v.number;
  static const Field<OrderUpdatePayload, Option<String>> _f$number = Field(
    'number',
    _$number,
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$total(OrderUpdatePayload v) => v.total;
  static const Field<OrderUpdatePayload, Option<double>> _f$total = Field(
    'total',
    _$total,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$itemsCount(OrderUpdatePayload v) => v.itemsCount;
  static const Field<OrderUpdatePayload, Option<int>> _f$itemsCount = Field(
    'itemsCount',
    _$itemsCount,
    opt: true,
    def: const Option.none(),
  );
  static Option<OrderStatus> _$status(OrderUpdatePayload v) => v.status;
  static const Field<OrderUpdatePayload, Option<OrderStatus>> _f$status = Field(
    'status',
    _$status,
    opt: true,
    def: const Option.none(),
    hook: OwnEnumHook(OrderStatus.values, OrderStatusValues.valueOf),
  );
  static Option<bool> _$isPaid(OrderUpdatePayload v) => v.isPaid;
  static const Field<OrderUpdatePayload, Option<bool>> _f$isPaid = Field(
    'isPaid',
    _$isPaid,
    opt: true,
    def: const Option.none(),
  );
  static Option<List<EnumValue<OrderService>>> _$services(
    OrderUpdatePayload v,
  ) => v.services;
  static const Field<OrderUpdatePayload, Option<List<EnumValue<OrderService>>>>
  _f$services = Field(
    'services',
    _$services,
    opt: true,
    def: const Option.none(),
    hook: OwnEnumHook(OrderService.values, OrderServiceValues.valueOf),
  );
  static Option<List<String>> _$tags(OrderUpdatePayload v) => v.tags;
  static const Field<OrderUpdatePayload, Option<List<String>>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$comment(OrderUpdatePayload v) => v.comment;
  static const Field<OrderUpdatePayload, Option<Option<String>>> _f$comment =
      Field('comment', _$comment, opt: true, def: const Option.none());
  static Option<Option<DateTime>> _$deliverAt(OrderUpdatePayload v) =>
      v.deliverAt;
  static const Field<OrderUpdatePayload, Option<Option<DateTime>>>
  _f$deliverAt = Field(
    'deliverAt',
    _$deliverAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<CustomerId>> _$customer(OrderUpdatePayload v) =>
      v.customer;
  static const Field<OrderUpdatePayload, Option<Option<CustomerId>>>
  _f$customer = Field(
    'customer',
    _$customer,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<OrderUpdatePayload> fields = const {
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
  static OrderUpdatePayload _instantiate(DecodingData data) {
    return OrderUpdatePayload(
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

mixin OrderUpdatePayloadMappable {
  String toJson() {
    return OrderUpdatePayloadMapper.ensureInitialized()
        .encodeJson<OrderUpdatePayload>(this as OrderUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return OrderUpdatePayloadMapper.ensureInitialized()
        .encodeMap<OrderUpdatePayload>(this as OrderUpdatePayload);
  }

  OrderUpdatePayloadCopyWith<
    OrderUpdatePayload,
    OrderUpdatePayload,
    OrderUpdatePayload
  >
  get copyWith =>
      _OrderUpdatePayloadCopyWithImpl<OrderUpdatePayload, OrderUpdatePayload>(
        this as OrderUpdatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return OrderUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as OrderUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return OrderUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as OrderUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return OrderUpdatePayloadMapper.ensureInitialized().hashValue(
      this as OrderUpdatePayload,
    );
  }
}

extension OrderUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, OrderUpdatePayload, $Out> {
  OrderUpdatePayloadCopyWith<$R, OrderUpdatePayload, $Out>
  get $asOrderUpdatePayload => $base.as(
    (v, t, t2) => _OrderUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class OrderUpdatePayloadCopyWith<
  $R,
  $In extends OrderUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<String>? number,
    Option<double>? total,
    Option<int>? itemsCount,
    Option<OrderStatus>? status,
    Option<bool>? isPaid,
    Option<List<EnumValue<OrderService>>>? services,
    Option<List<String>>? tags,
    Option<Option<String>>? comment,
    Option<Option<DateTime>>? deliverAt,
    Option<Option<CustomerId>>? customer,
  });
  OrderUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _OrderUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, OrderUpdatePayload, $Out>
    implements OrderUpdatePayloadCopyWith<$R, OrderUpdatePayload, $Out> {
  _OrderUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<OrderUpdatePayload> $mapper =
      OrderUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<String>? number,
    Option<double>? total,
    Option<int>? itemsCount,
    Option<OrderStatus>? status,
    Option<bool>? isPaid,
    Option<List<EnumValue<OrderService>>>? services,
    Option<List<String>>? tags,
    Option<Option<String>>? comment,
    Option<Option<DateTime>>? deliverAt,
    Option<Option<CustomerId>>? customer,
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
  OrderUpdatePayload $make(CopyWithData data) => OrderUpdatePayload(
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
  OrderUpdatePayloadCopyWith<$R2, OrderUpdatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _OrderUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

