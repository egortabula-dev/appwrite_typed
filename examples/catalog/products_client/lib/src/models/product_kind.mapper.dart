// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_kind.dart';

class ProductKindMapper extends EnumMapper<ProductKind> {
  ProductKindMapper._();

  static ProductKindMapper? _instance;
  static ProductKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductKindMapper._());
    }
    return _instance!;
  }

  static ProductKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ProductKind decode(dynamic value) {
    switch (value) {
      case 'physical':
        return ProductKind.physical;
      case 'digital':
        return ProductKind.digital;
      case 'gift-card':
        return ProductKind.giftCard;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ProductKind self) {
    switch (self) {
      case ProductKind.physical:
        return 'physical';
      case ProductKind.digital:
        return 'digital';
      case ProductKind.giftCard:
        return 'gift-card';
    }
  }
}

extension ProductKindMapperExtension on ProductKind {
  dynamic toValue() {
    ProductKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ProductKind>(this);
  }
}

