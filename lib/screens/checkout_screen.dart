import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/geocoding.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  final TextEditingController _notes = TextEditingController();

  String _payment = 'cash';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final Profile? profile = AppScope.read(context).profile;
    _name = TextEditingController(text: profile?.fullName ?? '');
    _phone = TextEditingController(text: profile?.phone ?? '');
    _address = TextEditingController(text: profile?.address ?? '');
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[_name, _phone, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.of(context);
    final Repository repo = AppScope.repoOf(context);
    final String paymentLabel = switch (_payment) {
      'vodafone' => context.t('vodafone_cash'),
      'instapay' => context.t('instapay'),
      _ => context.t('cash'),
    };
    try {
      // Coordinates for the tracker. Demo mode has its own fixed geography;
      // otherwise we ask Nominatim once, and a failure just means no pin.
      GeoPoint? destination;
      if (!repo.isDemo) {
        destination = await Geocoding.address(_address.text.trim());
      }
      final Profile? profile = state.profile;
      if (profile != null && !profile.isGuest) {
        await state.saveProfile(profile.copyWith(
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
          address: _address.text.trim(),
        ));
      }
      await repo.placeOrder(OrderDraft(
        customerName: _name.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        paymentMethod: paymentLabel,
        lines: state.cart,
        deliveryFee: state.settings.deliveryFee,
        destination: destination,
      ));
      state.clearCart();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const OrderSuccessScreen()),
      );
    } on AppException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final String currency = context.t('currency');
    final double fee = state.settings.deliveryFee;
    final double total = state.subtotal + fee;
    final bool belowMin = state.subtotal < state.settings.minOrder;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('checkout'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x8),
          children: <Widget>[
            Text(context.t('delivery_details'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _name,
              label: context.t('name'),
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.name],
              validator: (String? v) =>
                  (v ?? '').trim().isEmpty ? context.t('required_field') : null,
            ),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _phone,
              label: context.t('phone'),
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.telephoneNumber],
              validator: (String? v) {
                final String value = (v ?? '').trim();
                if (value.isEmpty) return context.t('required_field');
                if (value.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
                  return context.t('invalid_phone');
                }
                return null;
              },
            ),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _address,
              label: context.t('address'),
              icon: Icons.location_on_outlined,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.fullStreetAddress],
              validator: (String? v) =>
                  (v ?? '').trim().isEmpty ? context.t('required_field') : null,
            ),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _notes,
              label: context.t('notes'),
              hint: context.t('notes_hint'),
              icon: Icons.edit_note_rounded,
              maxLines: 2,
            ),
            const SizedBox(height: Space.x6),
            Text(context.t('payment_method'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.x3),
            _paymentOption(context, 'cash', Icons.payments_outlined, context.t('cash')),
            _paymentOption(context, 'vodafone', Icons.smartphone_rounded, context.t('vodafone_cash')),
            _paymentOption(context, 'instapay', Icons.account_balance_outlined, context.t('instapay')),
            const SizedBox(height: Space.x6),
            Text(context.t('order_summary'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.x3),
            Container(
              padding: const EdgeInsets.all(Space.x4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: AppColors.strokeSoft),
              ),
              child: Column(
                children: <Widget>[
                  ...state.cart.map((CartLine line) => Padding(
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AppColors.text,
                                    ),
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
                  _totalRow(context.t('subtotal'), Fmt.price(state.subtotal, currency)),
                  const SizedBox(height: Space.x2),
                  _totalRow(context.t('delivery_fee'), Fmt.price(fee, currency)),
                  const SizedBox(height: Space.x3),
                  _totalRow(context.t('total'), Fmt.price(total, currency), strong: true),
                ],
              ),
            ),
            if (belowMin) ...<Widget>[
              const SizedBox(height: Space.x3),
              Text(
                '${context.t('min_order_note')}: ${Fmt.price(state.settings.minOrder, currency)}',
                style: const TextStyle(color: AppColors.warning, fontSize: 12),
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: Space.x3),
              Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
            ],
            const SizedBox(height: Space.x6),
            AppButton(
              label: _busy ? context.t('placing_order') : context.t('place_order'),
              loading: _busy,
              onPressed: belowMin || state.cartIsEmpty ? null : _placeOrder,
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentOption(BuildContext context, String value, IconData icon, String label) {
    final bool selected = _payment == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: GestureDetector(
        onTap: () => setState(() => _payment = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3 + 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.gold.withValues(alpha: 0.08) : AppColors.surface,
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
              color: selected ? AppColors.gold : AppColors.stroke,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: selected ? AppColors.gold : AppColors.textFaint),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: selected ? AppColors.text : AppColors.textMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                size: 18,
                color: selected ? AppColors.gold : AppColors.stroke,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool strong = false}) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: strong ? AppColors.text : AppColors.textMuted,
            fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            fontSize: strong ? 14.5 : 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: strong ? AppColors.gold : AppColors.text,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
            fontSize: strong ? 16.5 : 13,
          ),
        ),
      ],
    );
  }
}
