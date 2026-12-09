import 'package:appwrite_functions_router/testing.dart';
import 'package:appwrite_typed/testing.dart';

/// Functions that run the function [function] in this process, through
/// `FunctionTester`, as the function `reports`.
FakeFunctions reportsInProcess(FunctionEntryPoint function) => FakeFunctions({
  'reports': (call) async {
    final response = await FunctionTester(function).send(
      call.method.value,
      call.path,
      text: call.body,
      headers: call.headers,
    );
    return FakeFunctionAnswer(
      response.status,
      body: response.text,
      headers: response.headers,
    );
  },
});
