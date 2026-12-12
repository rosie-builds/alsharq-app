import 'dart:async';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../widgets/active_order_strip.dart';
import '../widgets/app_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/status.dart';
import 'auth_screen.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  StreamSubscription<List<Order>>? _sub;
  List<Order>? _orders;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _sub?.cancel();
    _sub = AppScope.repoOf(context).orders().listen(
      (List<Order> value) => setState(() => _orders = value),
      onError: (Object e) => setState(() => _error = e),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Order? get _activeOrder {
    for (final Order order in _orders ?? <Order>[]) {
      if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled) {
        return order;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final Order? active = _activeOrder;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x2),
            child: Text(context.t('orders_title'), style: Theme.of(context).textTheme.displayMedium),
          ),
          if (active != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x3),
              child: ActiveOrderStrip(order: active),
            ),
          Expanded(
            child: !state.signedIn
                ? EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: context.t('login_required'),
                    body: context.t('orders_empty_body'),
                    action: AppButton(
                      label: context.t('login'),
                      expand: false,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                      ),
                    ),
                  )
                : _error != null
                    ? ErrorState(
                        title: context.t('error_title'),
                        body: context.t('error_body'),
                        retryLabel: context.t('retry'),
                        onRetry: () {
                          setState(() {
                            _error = null;
                            _orders = null;
                          });
                          _listen();
                        },
                      )
                    : _orders == null
                        ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                        : _orders!.isEmpty
                            ? EmptyState(
                                icon: Icons.receipt_long_rounded,
                                title: context.t('orders_empty_title'),
                                body: context.t('orders_empty_body'),
                                action: AppButton(
                                  label: context.t('browse_menu'),
                                  expand: false,
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () => state.openMenu(),
                                ),
                              )
                            : RefreshIndicator(
                                color: AppColors.gold,
                                backgroundColor: AppColors.surface,
                                onRefresh: () async {
                                  _listen();
                                  await Future<void>.delayed(const Duration(milliseconds: 300));
                                },
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    Space.x5,
                                    Space.x2,
                                    Space.x5,
                                    Space.x8,
                                  ),
                                  itemCount: _orders!.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: Space.x3),
                                  itemBuilder: (BuildContext context, int index) =>
                                      _OrderCard(order: _orders![index]),
                                ),
                              ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final String currency = context.t('currency');
    final String names = order.items
        .map((OrderItemLine line) => line.name(context.isArabic))
        .take(3)
        .join(' · ');
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(order: order)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: AppColors.strokeSoft),
          ),
          padding: const EdgeInsets.all(Space.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    Fmt.orderNumber(order.id),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(width: Space.x2),
                  Text(
                    Fmt.dateTime(order.createdAt, arabic: context.isArabic),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: Space.x2),
              Text(
                names,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.x3),
              Row(
                children: <Widget>[
                  Text(
                    '${order.itemCount} ×',
                    style: const TextStyle(color: AppColors.textFaint, fontSize: 11.5),
                  ),
                  const Spacer(),
                  Text(
                    Fmt.price(order.total, currency),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: Space.x1),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textFaint),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
