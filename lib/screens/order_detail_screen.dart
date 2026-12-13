import 'dart:async';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../widgets/delivery_map.dart';
import '../widgets/route_map.dart';
import '../widgets/status.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  StreamSubscription<List<Order>>? _sub;
  late Order _order = widget.order;

  @override
  void initState() {
    super.initState();
    _sub = AppScope.repoOf(context).orders().listen((List<Order> value) {
      final int index = value.indexWhere((Order o) => o.id == widget.order.id);
      if (index >= 0 && mounted) setState(() => _order = value[index]);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String currency = context.t('currency');
    final RestaurantSettings settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('order_details'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x8),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(Space.x4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.strokeSoft),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      '${context.t('order_number')} ${Fmt.orderNumber(_order.id)}',
                      style: text.titleMedium,
                    ),
                    const Spacer(),
                    StatusChip(status: _order.status),
                  ],
                ),
                const SizedBox(height: Space.x1),
                Text(
                  '${context.t('order_time')} · ${Fmt.dateTime(_order.createdAt, arabic: context.isArabic)}',
                  style: text.bodySmall,
                ),
                const SizedBox(height: Space.x5),
                StatusTimeline(status: _order.status),
              ],
            ),
          ),
          const SizedBox(height: Space.x4),
          _card(
            context,
            title: context.t('map_title'),
            child: Column(
              children: <Widget>[
                if (settings.location != null)
                  DeliveryMapCard(
                    restaurant: settings.location!,
                    destination: _order.destination ?? settings.location!,
                    progress: progressForStatusIndex(_order.status.flowIndex),
                    route: _order.route,
                    restaurantLabel: context.t('map_restaurant'),
                    addressLabel: context.t('map_you'),
                    riderLabel: context.t('map_rider'),
                    note: context.t('map_note'),
                    offlineNote: context.t('map_offline'),
                  )
                else
                  DeliveryRouteMap(
                    progress: progressForStatusIndex(_order.status.flowIndex),
                    restaurantLabel: context.t('map_restaurant'),
                    addressLabel: context.t('map_you'),
                    riderLabel: context.t('map_rider'),
                    note: context.t('map_note'),
                  ),
                const SizedBox(height: Space.x3),
                Row(
                  children: <Widget>[
                    const Icon(Icons.schedule_rounded, size: 15, color: AppColors.gold),
                    const SizedBox(width: Space.x2),
                    Text(
                      _etaLabel(context),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.text,
                          ),
                    ),
                    const Spacer(),
                    StatusChip(status: _order.status),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.x4),
          _card(
            context,
            title: context.t('order_summary'),
            child: Column(
              children: <Widget>[
                ..._order.items.map((OrderItemLine line) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.x2),
                      child: Row(
                        children: <Widget>[
                          Text(
                            '${line.quantity}×',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: Space.x2),
                          Expanded(
                            child: Text(
                              line.name(context.isArabic),
                              style: text.bodyMedium?.copyWith(color: AppColors.text),
                            ),
                          ),
                          Text(
                            Fmt.price(line.lineTotal, currency),
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    )),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: Space.x2),
                  child: Divider(),
                ),
                _row(context, context.t('subtotal'), Fmt.price(_order.subtotal, currency)),
                const SizedBox(height: Space.x1),
                _row(context, context.t('delivery_fee'), Fmt.price(_order.deliveryFee, currency)),
                const SizedBox(height: Space.x2),
                _row(context, context.t('total'), Fmt.price(_order.total, currency), strong: true),
              ],
            ),
          ),
          const SizedBox(height: Space.x4),
          _card(
            context,
            title: context.t('delivery_details'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _info(context, Icons.person_outline_rounded, _order.customerName),
                _info(context, Icons.phone_outlined, _order.phone, ltr: true),
                _info(context, Icons.location_on_outlined, _order.address),
                _info(context, Icons.payments_outlined, _order.paymentMethod),
                if ((_order.notes ?? '').isNotEmpty)
                  _info(context, Icons.edit_note_rounded, _order.notes!),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Rough arrival estimate from the order time and the delivery window.
  String _etaLabel(BuildContext context) {
    if (_order.status == OrderStatus.delivered) {
      return context.t('arriving_soon');
    }
    final RestaurantSettings settings = AppScope.of(context).settings;
    final DateTime eta = _order.createdAt.add(Duration(minutes: settings.deliveryMinutes));
    final int minutes = eta.difference(DateTime.now()).inMinutes;
    if (minutes <= 0) return context.t('arriving_soon');
    return '${context.t('eta')} ${minutes} ${context.t('minutes')}';
  }

  Widget _card(BuildContext context, {required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(Space.x4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.strokeSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Space.x3),
          child,
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool strong = false}) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: strong ? AppColors.text : AppColors.textMuted,
            fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            fontSize: strong ? 14 : 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: strong ? AppColors.gold : AppColors.text,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
            fontSize: strong ? 16 : 13,
          ),
        ),
      ],
    );
  }

  Widget _info(BuildContext context, IconData icon, String value, {bool ltr = false}) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.textFaint),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              value,
              // Phone numbers keep left-to-right order inside an RTL layout.
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: ltr ? TextAlign.start : null,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
