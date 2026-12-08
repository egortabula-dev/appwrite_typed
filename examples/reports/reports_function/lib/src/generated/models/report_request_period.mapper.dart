// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_request_period.dart';

class ReportRequestPeriodMapper extends EnumMapper<ReportRequestPeriod> {
  ReportRequestPeriodMapper._();

  static ReportRequestPeriodMapper? _instance;
  static ReportRequestPeriodMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportRequestPeriodMapper._());
    }
    return _instance!;
  }

  static ReportRequestPeriod fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ReportRequestPeriod decode(dynamic value) {
    switch (value) {
      case 'day':
        return ReportRequestPeriod.day;
      case 'week':
        return ReportRequestPeriod.week;
      case 'month':
        return ReportRequestPeriod.month;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ReportRequestPeriod self) {
    switch (self) {
      case ReportRequestPeriod.day:
        return 'day';
      case ReportRequestPeriod.week:
        return 'week';
      case ReportRequestPeriod.month:
        return 'month';
    }
  }
}

extension ReportRequestPeriodMapperExtension on ReportRequestPeriod {
  dynamic toValue() {
    ReportRequestPeriodMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ReportRequestPeriod>(this);
  }
}

