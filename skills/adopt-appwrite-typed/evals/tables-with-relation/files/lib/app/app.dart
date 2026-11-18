import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orders_app/orders/cubit/orders_cubit.dart';
import 'package:orders_app/orders/view/orders_page.dart';
import 'package:orders_repository/orders_repository.dart';

class App extends StatelessWidget {
  const App({
    required this.ordersRepository,
    required this.customerId,
    required this.managerId,
    super.key,
  });

  final OrdersRepository ordersRepository;
  final String customerId;
  final String managerId;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: ordersRepository,
      child: MaterialApp(
        title: 'Orders',
        home: BlocProvider(
          create: (context) {
            final cubit = OrdersCubit(
              ordersRepository: context.read<OrdersRepository>(),
              customerId: customerId,
              managerId: managerId,
            );
            unawaited(cubit.load());
            return cubit;
          },
          child: const OrdersPage(),
        ),
      ),
    );
  }
}
