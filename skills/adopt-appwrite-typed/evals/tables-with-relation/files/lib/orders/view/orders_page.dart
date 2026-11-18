import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orders_app/orders/cubit/orders_cubit.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unpaid orders')),
      body: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, state) {
          return switch (state.status) {
            OrdersStatus.initial || OrdersStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            OrdersStatus.failure => Center(
              child: Text(switch (state.error) {
                OrdersError.notFound => 'The order no longer exists',
                OrdersError.forbidden => 'You have no access to orders',
                OrdersError.unknown || null => 'Something went wrong',
              }),
            ),
            OrdersStatus.success => ListView(
              children: [
                for (final order in state.orders)
                  ListTile(
                    title: Text('${order.number} · ${order.total}'),
                    subtitle: Text(
                      order.customer?.name ?? 'No customer',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.check),
                      onPressed: () =>
                          context.read<OrdersCubit>().markPaid(order.id),
                    ),
                    onLongPress: () =>
                        context.read<OrdersCubit>().delete(order.id),
                  ),
              ],
            ),
          };
        },
      ),
    );
  }
}
