import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'checkout_session.dart';
import 'components.dart';
import 'customer_experience.dart';
import 'screen_spec.dart';
import 'tokens.dart';

enum _GatewayStage { form, processing, succeeded, failed }

class ScreenPage extends StatefulWidget {
  const ScreenPage({super.key, required this.spec, required this.api, required this.onOpen, this.role = 'customer', this.embedded = false, this.session, this.devTools = false, this.onBack, this.onDevToggle, this.onOpenCatalog});

  final ScreenSpec spec;
  final KhaanaApi api;
  final void Function(String id) onOpen;
  final String role;
  final bool embedded;
  final CheckoutSession? session;
  final bool devTools;
  final VoidCallback? onBack;
  final VoidCallback? onDevToggle;
  final VoidCallback? onOpenCatalog;

  @override
  State<ScreenPage> createState() => _ScreenPageState();
}

class _ScreenPageState extends State<ScreenPage> {
  Map<String, dynamic>? _data;
  Object? _error;
  var _loading = true;
  var _preview = 'ready';
  final _fields = <String, TextEditingController>{};
  String? _notice;
  String _delivery = 'express';
  String _slot = '1830';
  String _payment = 'Cash on delivery';
  var _qty = 1;
  var _riderOnline = true;
  Timer? _riderPoll;
  final _deliveryCode = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _cardHolder = TextEditingController();
  final _cardNumber = TextEditingController();
  final _cardExpiry = TextEditingController();
  final _cardCvv = TextEditingController();
  final _walletPhone = TextEditingController();
  _GatewayStage _gatewayStage = _GatewayStage.form;
  String? _gatewayError;
  late final CheckoutSession _ownedSession = CheckoutSession();
  CheckoutSession get _session => widget.session ?? _ownedSession;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
    for (final clause in widget.spec.clauses) {
      _fields[clause] = TextEditingController();
    }
    _load();
    if (widget.role == 'rider' && const {'E13-US2-UI2', 'E13-US1-UI1', 'E13-US4-UI1', 'E13-US1-UI3', 'E13-US3-UI1', 'E13-US3-UI2', 'E18-US2-UI1'}.contains(widget.spec.id)) {
      _riderPoll = Timer.periodic(const Duration(seconds: 2), (_) => _refreshQuietly());
    }
  }

  Future<void> _refreshQuietly() async {
    try {
      final data = await widget.api.state(role: widget.role);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = null;
      });
    } catch (_) {}
  }

  void _onSession() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _riderPoll?.cancel();
    _session.removeListener(_onSession);
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _deliveryCode.dispose();
    _identifier.dispose();
    _password.dispose();
    _cardHolder.dispose();
    _cardNumber.dispose();
    _cardExpiry.dispose();
    _cardCvv.dispose();
    _walletPhone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) {
      _error = null;
    } else if (mounted) {
      setState(() { _loading = true; _error = null; });
    }
    try {
      final data = await widget.api.state(role: widget.role);
      if (!mounted) return;
      setState(() { _data = data; _loading = false; });
      _captureOrder(data);
    } catch (err) {
      if (!mounted) return;
      setState(() { _error = err; _loading = false; });
    }
  }

  Future<void> _save() async {
    try {
      final saved = await widget.api.submit(widget.spec.id, {for (final e in _fields.entries) e.key: e.value.text}, role: widget.role);
      setState(() => _notice = 'Saved.');
      _data = await widget.api.state(role: widget.role);
      if (saved['saved'] is Map) setState(() {});
    } on ApiException catch (err) {
      setState(() => _notice = err.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final splash = kBrandSplashIds.contains(widget.spec.id);
    final theme = khaanaTheme();
    if (widget.embedded) {
      return Theme(data: theme, child: _body());
    }
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: splash ? KhaanaColors.charcoal : KhaanaColors.background,
        appBar: splash ? null : AppBar(
          title: BrandAppBarTitle(title: widget.spec.title, onLongPress: widget.onDevToggle),
          actions: [
            IconButton(tooltip: 'Reload', onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        body: _body(),
      ),
    );
  }

  void _captureOrder(Map<String, dynamic> data) {
    if (widget.role != 'customer') return;
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>();
    Map? current;
    if (_session.orderId != null) {
      current = orders.where((order) => '${order['id']}' == _session.orderId).firstOrNull;
    }
    current ??= orders.where((order) => order['status'] != 'delivered' && order['status'] != 'cancelled').firstOrNull;
    if (current != null) _session.rememberOrder(current);
  }

  Widget _body() {
    final splash = kBrandSplashIds.contains(widget.spec.id);
    final bare = widget.role == 'customer' && (widget.spec.id == 'E3-US1-UI1' || widget.spec.id == 'E17-US1-UI1');
    final Widget content;
    final trackingReady = widget.spec.id == 'E17-US1-UI1' && _session.activeOrder != null;
    if (_preview == 'loading' || (_loading && !trackingReady)) {
      content = Center(
        child: Padding(
          padding: KhaanaSpace.page,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (splash) ...[
              const BrandLogo(),
              const SizedBox(height: KhaanaSpace.s5),
            ] else if (bare) ...[
              const BrandLogo(variant: BrandLogoVariant.onLight),
              const SizedBox(height: KhaanaSpace.s4),
            ],
            const KhaanaSkeleton(),
            const SizedBox(height: KhaanaSpace.s3),
            Text('Loading', style: KhaanaType.body.copyWith(color: splash ? KhaanaColors.cream : null)),
          ]),
        ),
      );
    } else if (_preview == 'error' || _error != null) {
      final errWidget = KhaanaErrorState(title: 'Something went wrong', message: 'We could not load this page. Please try again.', actionLabel: 'Try again', onRetry: _load);
      content = splash
          ? Center(
              child: Padding(
                padding: KhaanaSpace.page,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const BrandLogo(),
                  const SizedBox(height: KhaanaSpace.s5),
                  KhaanaCard(child: errWidget),
                ]),
              ),
            )
          : bare
              ? Padding(
                  padding: KhaanaSpace.page,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Align(alignment: Alignment.centerLeft, child: BrandLogo(variant: BrandLogoVariant.onLight)),
                    const SizedBox(height: KhaanaSpace.s5),
                    Expanded(child: errWidget),
                  ]),
                )
              : errWidget;
    } else if (_preview == 'empty') {
      content = Padding(
        padding: KhaanaSpace.page,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (splash) ...[
            const Center(child: BrandLogo()),
            const SizedBox(height: KhaanaSpace.s5),
          ] else if (bare) ...[
            const Align(alignment: Alignment.centerLeft, child: BrandLogo(variant: BrandLogoVariant.onLight)),
            const SizedBox(height: KhaanaSpace.s4),
          ],
          Text(widget.spec.title, style: KhaanaType.title.copyWith(color: splash ? KhaanaColors.cream : null)),
          const SizedBox(height: KhaanaSpace.s3),
          KhaanaEmptyState(message: 'Nothing to show yet.', action: KhaanaButton(label: 'Refresh', onPressed: _load)),
        ]),
      );
    } else if (widget.spec.ownerOnly && widget.role == 'vendor_staff') {
      content = _message(widget.spec.title, 'You do not have access to this page.', 'Back', () => widget.onOpen('E7-US3-UI1'));
    } else {
      content = ListView(
        padding: KhaanaSpace.page,
        children: [
          if (_notice != null) Padding(padding: const EdgeInsets.only(bottom: KhaanaSpace.s3), child: Text(_notice!, style: KhaanaType.body.copyWith(color: splash ? KhaanaColors.cream : null))),
          _familyBody(),
        ],
      );
    }
    if (!widget.devTools) return content;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(KhaanaSpace.s4, KhaanaSpace.s3, KhaanaSpace.s4, 0),
        child: Wrap(spacing: KhaanaSpace.s2, children: [
          for (final state in ['ready', 'loading', 'empty', 'error'])
            ChoiceChip(label: Text(state), selected: _preview == state, onSelected: (_) => setState(() => _preview = state)),
        ]),
      ),
      Expanded(child: content),
    ]);
  }

  Widget _message(String title, String detail, String action, VoidCallback onPressed) {
    return Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: KhaanaType.title),
        const SizedBox(height: KhaanaSpace.s2),
        Text(detail, textAlign: TextAlign.center, style: KhaanaType.body.copyWith(color: KhaanaColors.muted)),
        const SizedBox(height: KhaanaSpace.s4),
        KhaanaButton(label: action, onPressed: onPressed),
      ]),
    ));
  }

  Widget _familyBody() {
    final data = _data ?? {};
    final journey = _journey(data);
    if (journey != null) return journey;
    switch (widget.spec.family) {
      case 'auth':
        return _auth();
      case 'dashboard':
        return _dashboard(data);
      case 'board':
        return _board(data);
      case 'map':
        return _map(data);
      case 'list':
        return _list(data);
      case 'finance':
        return _finance(data);
      case 'chat':
        return _chat();
      case 'overlay':
        return _overlay();
      case 'layout':
        return _layout();
      default:
        return _form();
    }
  }

  bool get _isSignIn => widget.spec.id == 'E1-US1-UI3' || widget.spec.id == 'E1-US2-UI2';

  Future<void> _submitSignIn() async {
    try {
      final signedIn = await widget.api.login(role: widget.spec.role == 'shared' ? widget.role : widget.spec.role, identifier: _identifier.text, password: _password.text);
      TextInput.finishAutofillContext(shouldSave: true);
      _session.signIn('${signedIn['token'] ?? ''}', '${(signedIn['user'] as Map?)?['name'] ?? ''}');
      final home = switch (widget.spec.role) { 'rider' => 'E13-US2-UI2', 'vendor' => 'E1-US3-UI5', 'admin' => 'E20-US4-UI1', _ => 'E3-US1-UI1' };
      widget.onOpen(home);
    } on ApiException catch (err) {
      _password.clear();
      if (mounted) setState(() => _notice = err.message);
    }
  }

  Widget _auth() {
    final Widget form;
    if (_isSignIn) {
      form = AutofillGroup(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            key: const Key('sign-in-identifier'),
            controller: _identifier,
            keyboardType: widget.spec.role == 'rider' ? TextInputType.phone : TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Mobile or email'),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('sign-in-password'),
            controller: _password,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _submitSignIn(),
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          const SizedBox(height: 16),
          _primary('Continue', _submitSignIn),
        ]),
      );
    } else {
      form = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: _fields.values.first, decoration: const InputDecoration(labelText: 'Mobile or email')),
      const SizedBox(height: 8),
      TextField(controller: _fields.values.elementAt(_fields.length > 1 ? 1 : 0), obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
      const SizedBox(height: 16),
      _primary('Continue', () async {
        try {
          final signedIn = await widget.api.login(role: widget.spec.role == 'shared' ? widget.role : widget.spec.role, identifier: _fields.values.first.text, password: _fields.values.elementAt(_fields.length > 1 ? 1 : 0).text);
          _session.signIn('${signedIn['token'] ?? ''}', '${(signedIn['user'] as Map?)?['name'] ?? ''}');
          final home = switch (widget.spec.role) { 'rider' => 'E13-US2-UI2', 'vendor' => 'E1-US3-UI5', 'admin' => 'E20-US4-UI1', _ => 'E3-US1-UI1' };
          widget.onOpen(home);
        } on ApiException catch (err) {
          setState(() => _notice = err.message);
        }
      }),
    ]);
    }
    if (!kBrandSplashIds.contains(widget.spec.id)) return form;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Center(child: BrandLogo()),
      const SizedBox(height: KhaanaSpace.s5),
      KhaanaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.spec.title, style: KhaanaType.title),
        const SizedBox(height: KhaanaSpace.s4),
        form,
      ])),
    ]);
  }

  Widget _dashboard(Map<String, dynamic> data) {
    if (widget.spec.role == 'rider' || widget.role == 'rider') {
      return _riderHome(data);
    }
    final orders = (data['orders'] as List?) ?? [];
    final finance = (data['finance'] as Map?) ?? {};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        _stat('Orders', '${orders.length}'),
        _stat('Revenue', 'Rs ${finance['revenue'] ?? 0}'),
        _stat('Kitchen', kitchenPace(((data['vendors'] as List?)?.isNotEmpty ?? false) ? (data['vendors'] as List).first['intakePercent'] : 0)),
      ]),
      const SizedBox(height: 12),
      ..._vendorCards(data),
      _primary('Save ${widget.spec.title}', _save),
    ]);
  }

  Widget _riderHome(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>().map(Map<String, dynamic>.from).toList();
    final active = orders.where((order) {
      final status = '${order['status']}';
      return status == 'ready' || status == 'ready_for_pickup' || status == 'picked_up';
    }).toList();
    final delivered = orders.where((order) => '${order['status']}' == 'delivered').toList();
    final riders = ((data['riders'] as List?) ?? []).whereType<Map>().toList();
    final vehicle = riders.isNotEmpty ? '${riders.first['vehicle'] ?? 'Motorbike'}' : 'Motorbike';
    final earnings = delivered.length * 180;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (active.isNotEmpty) ..._riderAlerts(data),
      KhaanaCard(
        padding: const EdgeInsets.symmetric(horizontal: KhaanaSpace.s3, vertical: KhaanaSpace.s2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_riderOnline ? 'Online for deliveries' : 'Offline', style: KhaanaType.heading),
                  Text(
                    _riderOnline ? '$vehicle · Approved · Ready for pickups' : '$vehicle · Go online for pickup alerts',
                    style: KhaanaType.caption,
                  ),
                ],
              ),
            ),
            Switch(
              value: _riderOnline,
              activeThumbColor: KhaanaColors.brand,
              onChanged: (value) => setState(() => _riderOnline = value),
            ),
          ],
        ),
      ),
      const SizedBox(height: KhaanaSpace.s3),
      Wrap(spacing: 8, runSpacing: 8, children: [
        _stat('Active trips', '${active.length}'),
        _stat('Delivered', '${delivered.length}'),
        _stat('Earnings', 'Rs $earnings'),
      ]),
      if (active.isEmpty) ...[
        const SizedBox(height: KhaanaSpace.s3),
        KhaanaEmptyState(
          message: _riderOnline
              ? 'No pickups right now. Orders appear here as soon as a kitchen marks them Ready.'
              : 'You are offline. Switch online to receive pickup alerts.',
        ),
      ],
      const SizedBox(height: KhaanaSpace.s3),
      _primary('Refresh pickups', _load),
    ]);
  }

  List<Widget> _riderAlerts(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>().map(Map<String, dynamic>.from).where((order) {
      final status = '${order['status']}';
      return status == 'ready' || status == 'ready_for_pickup' || status == 'picked_up';
    });
    if (orders.isEmpty) return const [];
    return [
      for (final order in orders) _riderAlertCard(order),
      const SizedBox(height: 12),
    ];
  }

  Widget _riderAlertCard(Map<String, dynamic> order) {
    final id = '${order['id']}';
    final status = '${order['status']}';
    final pickup = status == 'ready' || status == 'ready_for_pickup';
    final customerName = '${order['customer'] ?? ''}'.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KhaanaSpace.s3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(
            children: [
              Expanded(child: Text(pickup ? 'Pickup alert' : 'Out for delivery', style: const TextStyle(fontWeight: FontWeight.w800))),
              KhaanaStatusBadge(label: pickup ? 'Ready' : 'Picked up', tone: pickup ? 'available' : 'info'),
            ],
          ),
          const SizedBox(height: 8),
          Text('$id · ${order['vendorName'] ?? 'Kitchen'} · ${order['slotLabel'] ?? ''}'),
          if (customerName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Customer: $customerName', style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.muted)),
          ],
          const SizedBox(height: 12),
          if (pickup) ...[
            KhaanaButton(label: 'Pick up', tall: true, onPressed: () => _advance(id, 'pickup', role: 'rider')),
            const SizedBox(height: 8),
            KhaanaButton(label: 'Open pickup route', variant: KhaanaButtonVariant.ghost, onPressed: () => widget.onOpen('E13-US1-UI1')),
          ],
          if (!pickup) ...[
            TextField(
              controller: _deliveryCode,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '6-digit delivery code'),
              onSubmitted: (code) => _advance(id, 'deliver', role: 'rider', code: code),
            ),
            const SizedBox(height: 8),
            KhaanaButton(label: 'Deliver', tall: true, onPressed: () => _advance(id, 'deliver', role: 'rider', code: _deliveryCode.text)),
            const SizedBox(height: 8),
            KhaanaButton(label: 'Open drop-off route', variant: KhaanaButtonVariant.ghost, onPressed: () => widget.onOpen('E13-US3-UI1')),
          ],
        ]),
      ),
    );
  }

  Widget _board(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).cast<Map>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final status in ['new', 'preparing', 'ready', 'picked_up', 'delivered'])
        _card(status, [
          for (final order in orders.where((o) => o['status'] == status || (status == 'ready' && o['status'] == 'ready_for_pickup')))
            ListTile(
              title: Text('${order['id']}'),
              subtitle: Text('Code ${order['code'] ?? ''}'),
              trailing: Wrap(spacing: 4, children: [
                if (status == 'new') TextButton(onPressed: () => _advance('${order['id']}', 'accept'), child: const Text('Accept')),
                if (status == 'preparing') TextButton(onPressed: () => _advance('${order['id']}', 'ready'), child: const Text('Ready')),
                if (status == 'ready' && order['status'] != 'picked_up') TextButton(onPressed: () => _advance('${order['id']}', 'pickup', role: 'rider'), child: const Text('Pick up')),
              ]),
            ),
          if (orders.every((o) => o['status'] != status && !(status == 'ready' && o['status'] == 'ready_for_pickup'))) const Text('No orders in this column.'),
        ]),
      _primary('Refresh board', () => _load()),
    ]);
  }

  Future<void> _advance(String id, String action, {String role = 'vendor_staff', String? code}) async {
    try {
      final updated = await widget.api.advance(id, action, role: role, code: code);
      await _load();
      final status = '${updated['status']}';
      final notice = switch (action) {
        'pickup' => 'Picked up $id. Enter the delivery code when you arrive.',
        'deliver' when status == 'delivered' => '$id is delivered.',
        _ => '$id is now $action.',
      };
      setState(() => _notice = notice);
    } on ApiException catch (err) {
      setState(() => _notice = _friendlyActionNotice(action, err.message));
    }
  }

  String _friendlyActionNotice(String action, String message) {
    final lower = message.toLowerCase();
    if (action == 'pickup' && (lower.contains('picked') || lower.contains('not ready'))) {
      return lower.contains('not ready') ? 'This order is not ready for pickup yet.' : 'This order is already picked up. Enter the delivery code.';
    }
    if (action == 'deliver' && lower.contains('already delivered')) return 'This order is already delivered.';
    return message;
  }

  Widget _map(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).cast<Map>();
    final current = orders.isEmpty ? null : orders.first;
    final status = '${current?['status'] ?? ''}';
    final riderScreen = widget.spec.role == 'rider';
    final awaitingPickup = status == 'ready' || status == 'ready_for_pickup';
    final outForDelivery = status == 'picked_up';
    final id = '${current?['id'] ?? ''}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        height: 140,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: KhaanaColors.cream, borderRadius: BorderRadius.circular(KhaanaRadius.card)),
        child: Text('Delivery area', style: KhaanaType.body.copyWith(color: KhaanaColors.ink)),
      ),
      const SizedBox(height: 8),
      Text(current == null ? 'F-11 Markaz, Islamabad' : '$id · $status · ${current['slotLabel'] ?? ''}'),
      const SizedBox(height: 8),
      if (current != null && riderScreen && outForDelivery)
        TextField(
          controller: _deliveryCode,
          decoration: const InputDecoration(labelText: '6-digit delivery code'),
          onSubmitted: (code) => _advance(id, 'deliver', role: 'rider', code: code),
        ),
      if (current == null)
        _primary('Waiting for an order', () { _load(); })
      else if (riderScreen && outForDelivery)
        _primary('Deliver', () => _advance(id, 'deliver', role: 'rider', code: _deliveryCode.text))
      else if (riderScreen && awaitingPickup)
        _primary('Pick up', () => _advance(id, 'pickup', role: 'rider'))
      else if (riderScreen && status == 'delivered')
        _primary('Delivered', () {})
      else
        _primary('Update $id', () => _advance(id, 'pickup', role: 'rider')),
    ]);
  }

  Widget _list(Map<String, dynamic> data) {
    if (widget.spec.role == 'rider' || widget.role == 'rider') {
      return _riderSettings();
    }
    final menu = ((data['menu'] as List?) ?? []).cast<Map>();
    final query = _fields.values.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: query, decoration: const InputDecoration(labelText: 'Search'), onChanged: (_) => setState(() {})),
      const SizedBox(height: 8),
      for (final item in menu.where((item) => item['name'].toString().toLowerCase().contains(query.text.toLowerCase())))
        ListTile(
          title: Text('${item['name']}'),
          subtitle: Text(item['available'] == false ? 'Unavailable' : 'Rs ${item['price']} · ${item['allergens']}'),
          enabled: item['available'] != false,
          onTap: () => widget.onOpen(widget.spec.role == 'customer' ? 'E3-US1-UI3' : widget.spec.id),
        ),
      if (menu.isEmpty) const Text('No items match.'),
      _primary('Save filters', _save),
    ]);
  }

  Widget _riderSettings() {
    final items = const [
      ('Navigation preference', 'In-app map or external maps', 'E13-US5-UI1'),
      ('Display and alerts', 'High-contrast mode and pickup alert volume', 'E16-US2-UI1'),
      ('Data saver', 'Lighter map and GPS recovery', 'E16-US3-UI1'),
      ('Tariff settings', 'Base fare and per-kilometre rate', 'E15-US1-UI1'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (title, subtitle, target) in items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => widget.onOpen(target),
        ),
      const SizedBox(height: KhaanaSpace.s3),
      _primary('Sign out', () {
        _session.signOut();
        widget.onOpen('E1-US2-UI2');
      }),
    ]);
  }

  Widget _finance(Map<String, dynamic> data) {
    if (widget.spec.role == 'rider' || widget.role == 'rider') {
      return _riderEarnings(data);
    }
    final finance = (data['finance'] as Map?) ?? {};
    final invoices = ((data['invoices'] as List?) ?? []).cast<Map>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _stat('Revenue', 'Rs ${finance['revenue'] ?? 0}'),
      _stat('Commission', 'Rs ${finance['commission'] ?? 0}'),
      const SizedBox(height: 8),
      for (final invoice in invoices) Text('${invoice['id']} · Rs ${invoice['total']} · ${invoice['status']}'),
      if (invoices.isEmpty) const Text('No invoices yet. A delivered order creates one.'),
      _primary('Record note', _save),
    ]);
  }

  Widget _riderEarnings(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>().map(Map<String, dynamic>.from).toList();
    final delivered = orders.where((order) => '${order['status']}' == 'delivered').toList();
    final earnings = delivered.length * 180;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        _stat('Deliveries', '${delivered.length}'),
        _stat('Shift earnings', 'Rs $earnings'),
        _stat('Base + distance', delivered.isEmpty ? 'Rs 0' : 'Rs 180 / trip'),
      ]),
      const SizedBox(height: KhaanaSpace.s3),
      if (delivered.isEmpty)
        const KhaanaEmptyState(message: 'No completed deliveries yet. Earnings update once an order is delivered.')
      else
        for (final order in delivered)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${order['id']} · ${order['vendorName'] ?? 'Kitchen'}'),
            subtitle: Text('Delivered · Slot ${order['slotLabel'] ?? '—'}'),
            trailing: const Text('Rs 180', style: TextStyle(fontWeight: FontWeight.w800)),
            onTap: () => widget.onOpen('E15-US3-UI2'),
          ),
      const SizedBox(height: KhaanaSpace.s3),
      if (widget.spec.id != 'E15-US3-UI1')
        KhaanaButton(label: 'View shift invoice', variant: KhaanaButtonVariant.ghost, onPressed: () => widget.onOpen('E15-US3-UI1')),
      if (widget.spec.id != 'E1-US2-UI10')
        KhaanaButton(label: 'Delivery history', variant: KhaanaButtonVariant.ghost, onPressed: () => widget.onOpen('E1-US2-UI10')),
      const SizedBox(height: KhaanaSpace.s2),
      _primary('Refresh earnings', _load),
    ]);
  }

  Widget _chat() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: _fields.values.first, decoration: const InputDecoration(labelText: 'Ask about an order, menu, or delivery')),
      _primary('Send', () => setState(() => _notice = 'I can open your latest order or the kitchen board.')),
    ]);
  }

  Widget _overlay() {
    return _card(widget.spec.title, [
      _primary('Confirm', _save),
      TextButton(onPressed: () => widget.onOpen(_homeFor(widget.role)), child: const Text('Close')),
    ]);
  }

  Widget _layout() {
    return Column(children: [
      Row(children: [
        Expanded(child: _card('Phone', const [Text('A single column for a phone.')])),
        const SizedBox(width: 8),
        Expanded(child: _card('Desktop', const [Text('A side menu and a wider table.')])),
      ]),
      _primary('Save layout note', _save),
    ]);
  }

  Widget _form() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.spec.id == 'E14-US2-UI1')
        RadioGroup<String>(
          groupValue: _delivery,
          onChanged: (value) { if (value != null) setState(() => _delivery = value); },
          child: const Column(children: [
            RadioListTile(value: 'express', title: Text('Express')),
            RadioListTile(value: 'pooled', title: Text('Pooled · 30% off the delivery fee, extra 10–15 min, not guaranteed')),
          ]),
        ),
      if (widget.spec.id == 'E5-US3-UI1')
        for (final slot in (((_data?['slots'] as List?) ?? []).cast<Map>()))
          ListTile(
            title: Text('${slot['label']}'),
            subtitle: Text(kitchenPace(slot['percent'], slot['band'])),
            selected: _slot == slot['id'],
            enabled: slot['bookable'] == true,
            onTap: () => setState(() => _slot = '${slot['id']}'),
          ),
      if (widget.spec.id == 'E3-US3-UI1')
        RadioGroup<String>(
          groupValue: _payment,
          onChanged: (value) { if (value != null) setState(() => _payment = value); },
          child: Column(children: [
            for (final method in ['Cash on delivery', 'JazzCash', 'Easypaisa', 'Card'])
              RadioListTile<String>(value: method, title: Text(method)),
          ]),
        ),
      if (widget.spec.id == 'E3-US2-UI2' || widget.spec.id == 'E4-US1-UI1')
        Row(children: [
          const Text('Quantity'),
          IconButton(onPressed: () => setState(() => _qty = (_qty - 1).clamp(1, 20)), icon: const Icon(Icons.remove)),
          Text('$_qty'),
          IconButton(onPressed: () => setState(() => _qty += 1), icon: const Icon(Icons.add)),
        ]),
      ..._clauseFields(),
      _primary(widget.spec.id == 'E3-US2-UI2' ? 'Place order' : 'Save', widget.spec.id == 'E3-US2-UI2' ? _place : _save),
    ]);
  }

  Future<void> _place() async {
    if (!_session.isCashOnDelivery && !_session.paymentAuthorized) {
      widget.onOpen('E3-US3-UI2');
      return;
    }
    try {
      final order = await widget.api.placeOrder(_session.orderBody());
      _session.rememberOrder(order);
      _session.clearPaymentAuthorization();
      widget.onOpen('E17-US1-UI1');
    } on ApiException catch (err) {
      setState(() => _notice = err.message);
    }
  }

  Widget? _journey(Map<String, dynamic> data) {
    if (widget.spec.role == 'rider' || widget.role == 'rider') {
      return _riderJourney(data);
    }
    switch (widget.spec.id) {
      case 'E3-US1-UI1':
        return CustomerHome(data: data, onOpen: widget.onOpen, onVendor: _session.selectVendor, onDevToggle: widget.onDevToggle, onOpenCatalog: widget.onOpenCatalog, devTools: widget.devTools);
      case 'E17-US1-UI1':
        return CustomerTracking(
          order: _trackedOrder(data),
          vendorName: _session.vendorName,
          onOpen: widget.onOpen,
          onBack: widget.onBack,
          onDevToggle: widget.onDevToggle,
          onOpenCatalog: widget.onOpenCatalog,
          devTools: widget.devTools,
          onRateRider: (orderId, rating, comment) async {
            final result = await widget.api.rateRider(orderId, rating: rating, comment: comment);
            if (result['order'] is Map) {
              _session.rememberOrder(result['order'] as Map);
            }
            await _load();
          },
        );
      case 'E3-US1-UI2':
        return _menuList(data);
      case 'E3-US1-UI3':
        return _itemDetail(data);
      case 'E4-US1-UI1':
        return _customize();
      case 'E3-US2-UI1':
        return _cart();
      case 'E14-US2-UI1':
        return _deliveryChoice();
      case 'E5-US3-UI1':
        return _slotChoice(data);
      case 'E3-US3-UI1':
        return _paymentChoice();
      case 'E3-US3-UI2':
        return _paymentGateway();
      case 'E10-US3-UI1':
        return _paymentFailedScreen();
      case 'E3-US2-UI2':
        return _review();
      case 'E3-US4-UI2':
        return _placed();
      case 'E17-US2-UI1':
        return _orderList(data);
      default:
        return null;
    }
  }

  Map<String, dynamic>? _activeRiderOrder(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>().map(Map<String, dynamic>.from).toList();
    final active = orders.where((order) {
      final status = '${order['status']}';
      return status == 'ready' || status == 'ready_for_pickup' || status == 'picked_up';
    }).firstOrNull;
    return active ?? orders.firstOrNull;
  }

  Widget? _riderJourney(Map<String, dynamic> data) {
    final current = _activeRiderOrder(data);
    final id = '${current?['id'] ?? ''}';
    final status = '${current?['status'] ?? ''}';
    final awaitingPickup = status == 'ready' || status == 'ready_for_pickup';
    final outForDelivery = status == 'picked_up';
    switch (widget.spec.id) {
      case 'E13-US2-UI2':
        return _riderHome(data);
      case 'E13-US1-UI1': // Head to pickup
      case 'E13-US4-UI1': // At the store
      case 'E13-US1-UI3': // Pickup handover
      case 'E13-US3-UI1': // Head to drop-off
      case 'E13-US3-UI2': // Delivery code entry
        if (current == null) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const KhaanaEmptyState(message: 'No active delivery assigned yet. Ready orders will appear here automatically.'),
            const SizedBox(height: KhaanaSpace.s3),
            _primary('Refresh deliveries', _load),
          ]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: KhaanaColors.cream, borderRadius: BorderRadius.circular(KhaanaRadius.card)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.two_wheeler, color: KhaanaColors.brand, size: 32),
                const SizedBox(height: KhaanaSpace.s1),
                Text(awaitingPickup ? 'Pickup at ${current['vendorName'] ?? 'Kitchen'}' : 'Drop-off · F-11, Islamabad', style: KhaanaType.body.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          KhaanaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(id, style: KhaanaType.heading)),
                KhaanaStatusBadge(
                  label: awaitingPickup ? 'Ready for pickup' : outForDelivery ? 'Out for delivery' : orderStage(status),
                  tone: awaitingPickup ? 'available' : outForDelivery ? 'info' : 'limited',
                ),
              ]),
              const SizedBox(height: KhaanaSpace.s2),
              Text('Kitchen: ${current['vendorName'] ?? 'BakeCharm'} · Slot ${current['slotLabel'] ?? '—'}'),
              if (current['customer'] != null) Text('Customer: ${current['customer']}'),
              if (current['payment'] != null) Text('Payment: ${current['payment']} · Rs ${current['total'] ?? ''}'),
            ]),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          if (outForDelivery) ...[
            TextField(
              controller: _deliveryCode,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '6-digit delivery code'),
              onSubmitted: (code) async {
                await _advance(id, 'deliver', role: 'rider', code: code);
                if (mounted && _notice == '$id is delivered.') widget.onOpen('E13-US3-UI4');
              },
            ),
            const SizedBox(height: KhaanaSpace.s3),
            _primary('Deliver', () async {
              await _advance(id, 'deliver', role: 'rider', code: _deliveryCode.text);
              if (mounted && _notice == '$id is delivered.') widget.onOpen('E13-US3-UI4');
            }),
          ] else if (awaitingPickup) ...[
            if (widget.spec.id == 'E13-US1-UI1')
              KhaanaButton(label: 'Arrived at store', variant: KhaanaButtonVariant.secondary, onPressed: () => widget.onOpen('E13-US4-UI1')),
            if (widget.spec.id == 'E13-US4-UI1')
              KhaanaButton(label: 'Go to handover', variant: KhaanaButtonVariant.secondary, onPressed: () => widget.onOpen('E13-US1-UI3')),
            const SizedBox(height: KhaanaSpace.s2),
            _primary('Pick up', () async {
              await _advance(id, 'pickup', role: 'rider');
              if (mounted && (_notice?.startsWith('Picked up') ?? false)) widget.onOpen('E13-US3-UI1');
            }),
          ] else
            _primary('Back to rider home', () => widget.onOpen('E13-US2-UI2')),
        ]);
      case 'E13-US3-UI4': // Delivered
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          KhaanaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const KhaanaStatusBadge(label: 'Delivered', tone: 'available'),
              const SizedBox(height: KhaanaSpace.s2),
              Text(current == null ? 'Delivery completed' : '$id delivered', style: KhaanaType.title),
              const SizedBox(height: KhaanaSpace.s2),
              const Text('Base fee: Rs 120'),
              const Text('Distance fee: Rs 60'),
              const Text('Waiting fee: Rs 0'),
              const SizedBox(height: KhaanaSpace.s2),
              const Text('Total earned: Rs 180', style: KhaanaType.heading),
            ]),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          _primary('Back to rider home', () => widget.onOpen('E13-US2-UI2')),
        ]);
      case 'E1-US2-UI11': // Rider profile
        final riders = ((data['riders'] as List?) ?? []).whereType<Map>().toList();
        final rider = riders.isNotEmpty ? riders.first : const {'name': 'Hamza Ali', 'vehicle': 'Motorbike', 'approved': true};
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          KhaanaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${rider['name'] ?? 'Hamza Ali'}', style: KhaanaType.title),
              const SizedBox(height: KhaanaSpace.s1),
              Text('Vehicle: ${rider['vehicle'] ?? 'Motorbike'}'),
              const SizedBox(height: KhaanaSpace.s2),
              KhaanaStatusBadge(label: rider['approved'] == false ? 'Pending review' : 'Approved rider', tone: rider['approved'] == false ? 'limited' : 'available'),
            ]),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Delivery history'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onOpen('E1-US2-UI10'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('My ratings'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onOpen('E18-US2-UI1'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Settings'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onOpen('E1-US2-UI12'),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          _primary('Sign out', () {
            _session.signOut();
            widget.onOpen('E1-US2-UI2');
          }),
        ]);
      case 'E18-US2-UI1': // My ratings
        return _riderRatings(data);
      default:
        return null;
    }
  }

  Widget _riderRatings(Map<String, dynamic> data) {
    final raw = data['riderRatings'];
    final ratings = raw is List
        ? raw.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : <Map<String, dynamic>>[
            {'id': 'RAT-1', 'orderId': 'KG-1039', 'customer': 'Ayesha Khan', 'rating': 5, 'comment': 'Arrived right on time and handled the cake carefully.', 'date': '2026-12-01'},
            {'id': 'RAT-2', 'orderId': 'KG-1035', 'customer': 'Bilal Ahmed', 'rating': 5, 'comment': 'Polite rider and clear delivery updates.', 'date': '2026-11-30'},
            {'id': 'RAT-3', 'orderId': 'KG-1031', 'customer': 'Sana Tariq', 'rating': 4, 'comment': 'Quick pickup from BakeCharm, smooth handover.', 'date': '2026-11-29'},
          ];
    final count = ratings.length;
    final totalScore = ratings.fold<double>(0, (sum, item) => sum + ((item['rating'] as num?)?.toDouble() ?? 5.0));
    final average = count == 0 ? 0.0 : totalScore / count;
    final fiveStars = ratings.where((item) => ((item['rating'] as num?)?.toInt() ?? 0) >= 5).length;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KhaanaCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Rider rating overview', style: KhaanaType.eyebrow),
          const SizedBox(height: KhaanaSpace.s2),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Text(count == 0 ? '—' : average.toStringAsFixed(1), style: KhaanaType.display),
            const SizedBox(width: KhaanaSpace.s2),
            Row(children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= average.round() ? Icons.star : Icons.star_border,
                  color: KhaanaColors.brand,
                  size: 22,
                ),
            ]),
          ]),
          const SizedBox(height: KhaanaSpace.s1),
          Text(
            count == 0 ? 'No customer ratings yet.' : 'Based on $count customer ratings',
            style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.muted),
          ),
          const SizedBox(height: KhaanaSpace.s3),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _stat('Average', count == 0 ? '—' : '${average.toStringAsFixed(1)} / 5'),
            _stat('Total ratings', '$count'),
            _stat('5-star trips', '$fiveStars'),
          ]),
        ]),
      ),
      const SizedBox(height: KhaanaSpace.s4),
      Text('Recent comments', style: KhaanaType.heading),
      const SizedBox(height: KhaanaSpace.s2),
      if (ratings.isEmpty)
        const KhaanaEmptyState(message: 'No customer ratings yet. Completed deliveries will appear here once rated.')
      else
        for (final item in ratings) ...[
          KhaanaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                  child: Text(
                    '${item['customer'] ?? 'Customer'} · ${item['orderId'] ?? ''}',
                    style: KhaanaType.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${((item['rating'] as num?)?.toInt() ?? 5)} ★',
                  style: KhaanaType.body.copyWith(color: KhaanaColors.brandText, fontWeight: FontWeight.w800),
                ),
              ]),
              if ((item['date'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: KhaanaSpace.s1),
                Text('${item['date']}', style: KhaanaType.caption),
              ],
              const SizedBox(height: KhaanaSpace.s2),
              Text('${item['comment'] ?? ''}', style: KhaanaType.bodySmall),
            ]),
          ),
          const SizedBox(height: KhaanaSpace.s2),
        ],
      _primary('Refresh ratings', _load),
    ]);
  }

  Map<String, dynamic>? _trackedOrder(Map<String, dynamic> data) {
    final live = _session.activeOrder;
    if (live != null && (_session.orderId == null || '${live['id']}' == _session.orderId)) return live;
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>();
    if (_session.orderId != null) {
      final match = orders.where((order) => '${order['id']}' == _session.orderId).firstOrNull;
      if (match != null) return Map<String, dynamic>.from(match);
    }
    final active = orders.where((order) => order['status'] != 'delivered' && order['status'] != 'cancelled').firstOrNull;
    return active == null ? null : Map<String, dynamic>.from(active);
  }

  Widget _menuList(Map<String, dynamic> data) {
    final menu = ((data['menu'] as List?) ?? []).cast<Map>().where((item) => item['vendorId'] == null || item['vendorId'] == _session.vendorId);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_session.vendorName, style: KhaanaType.heading),
      for (final item in menu)
        ListTile(
          title: Text('${item['name']}'),
          subtitle: Text(item['available'] == false ? 'Sold out' : 'Rs ${item['price']} · ${item['allergens'] ?? ''}'),
          enabled: item['available'] != false,
          onTap: item['available'] == false ? null : () { _session.selectItem(item); widget.onOpen('E3-US1-UI3'); },
        ),
      _primary('Open cart', () => widget.onOpen('E3-US2-UI1')),
    ]);
  }

  Widget _itemDetail(Map<String, dynamic> data) {
    final item = ((data['menu'] as List?) ?? []).cast<Map>().where((entry) => entry['id'] == _session.itemId).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_session.itemName, style: KhaanaType.title),
      Text('Rs ${_session.price} · ${_session.fragile ? 'Fragile · express only' : 'Can be pooled'}'),
      if (item != null) Text('Allergens: ${item['allergens'] ?? 'None listed'}', style: KhaanaType.body.copyWith(color: KhaanaColors.full)),
      Text(_session.available ? 'Available' : 'Sold out'),
      Row(children: [
        const Text('Quantity'),
        IconButton(onPressed: () => _session.setQty(_session.qty - 1), icon: const Icon(Icons.remove)),
        Text('${_session.qty}'),
        IconButton(onPressed: () => _session.setQty(_session.qty + 1), icon: const Icon(Icons.add)),
      ]),
      _primary(_session.available ? 'Add to cart' : 'Sold out', _session.available ? () => widget.onOpen('E4-US1-UI1') : () {}),
    ]);
  }

  Widget _customize() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${_session.itemName} · qty ${_session.qty}'),
      TextField(
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Instructions for the kitchen'),
        onChanged: _session.setNote,
      ),
      Text('${_session.note.length}/500'),
      _primary('Save customization', () => widget.onOpen('E3-US2-UI1')),
    ]);
  }

  Widget _cart() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${_session.qty} × ${_session.itemName}', style: const TextStyle(fontWeight: FontWeight.w800)),
      Text(_session.note.isEmpty ? 'No kitchen note' : _session.note),
      Text('Food Rs ${_session.food}'),
      Text('One kitchen per order: ${_session.vendorName}'),
      _primary('Choose delivery', () => widget.onOpen('E14-US2-UI1')),
    ]);
  }

  Widget _deliveryChoice() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      RadioGroup<String>(
        groupValue: _session.delivery,
        onChanged: (value) {
          if (value == null) return;
          if (value == 'pooled' && _session.fragile) {
            setState(() => _notice = 'A fragile item must use express delivery.');
            return;
          }
          _session.setDelivery(value);
        },
        child: Column(children: [
          const RadioListTile(value: 'express', title: Text('Express'), subtitle: Text('Rs 180')),
          RadioListTile(value: 'pooled', title: const Text('Pooled'), subtitle: Text(_session.fragile ? 'Not available for fragile items' : '30% off the delivery fee, extra 10–15 min, not guaranteed'), enabled: !_session.fragile),
        ]),
      ),
      _primary('Choose a slot', () => widget.onOpen('E5-US3-UI1')),
    ]);
  }

  Widget _slotChoice(Map<String, dynamic> data) {
    final slots = ((data['slots'] as List?) ?? []).cast<Map>().where((slot) => slot['vendorId'] == null || slot['vendorId'] == _session.vendorId);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final slot in slots)
        ListTile(
          title: Text('${slot['label']}'),
          subtitle: Text(kitchenPace(slot['percent'], slot['band'])),
          selected: _session.slotId == slot['id'],
          enabled: slot['bookable'] == true,
          onTap: slot['bookable'] == true ? () => _session.selectSlot(slot) : null,
        ),
      _primary('Hold this slot', () async {
        try {
          await widget.api.holdSlot(_session.slotId);
          setState(() => _notice = 'Slot held for 5 minutes.');
          widget.onOpen('E3-US3-UI1');
        } on ApiException catch (err) {
          setState(() => _notice = err.message);
        }
      }),
    ]);
  }

  Widget _paymentChoice() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      RadioGroup<String>(
        groupValue: _session.payment,
        onChanged: (value) { if (value != null) _session.setPayment(value); },
        child: Column(children: [
          for (final method in ['Cash on delivery', 'JazzCash', 'Easypaisa', 'Card'])
            RadioListTile<String>(value: method, title: Text(method)),
        ]),
      ),
      if (widget.devTools) SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Simulate a failed card payment'),
        value: _session.simulatePaymentFailure,
        onChanged: _session.setPaymentFailure,
      ),
      _primary(
        _session.isCashOnDelivery ? 'Review order' : 'Continue to payment',
        () => widget.onOpen(_session.isCashOnDelivery ? 'E3-US2-UI2' : 'E3-US3-UI2'),
      ),
    ]);
  }

  String get _gatewayMethod => _session.isCashOnDelivery ? 'Card' : _session.payment;

  Future<void> _submitGatewayPayment() async {
    final method = _gatewayMethod;
    late final String accountLabel;
    late final bool declineByInput;

    if (method == 'Card') {
      final holder = _cardHolder.text.trim();
      final digits = _cardNumber.text.replaceAll(RegExp(r'\D'), '');
      final expiry = _cardExpiry.text.trim();
      final cvv = _cardCvv.text.replaceAll(RegExp(r'\D'), '');
      if (holder.isEmpty) {
        setState(() => _gatewayError = 'Enter the cardholder name.');
        return;
      }
      if (digits.length < 13 || digits.length > 19) {
        setState(() => _gatewayError = 'Enter a valid 13 to 19 digit card number.');
        return;
      }
      final expMatch = RegExp(r'^(\d{2})\/(\d{2})$').firstMatch(expiry);
      final month = expMatch == null ? 0 : int.tryParse(expMatch.group(1)!) ?? 0;
      if (expMatch == null || month < 1 || month > 12) {
        setState(() => _gatewayError = 'Enter expiry in MM/YY format.');
        return;
      }
      if (cvv.length < 3 || cvv.length > 4) {
        setState(() => _gatewayError = 'Enter a valid 3 or 4 digit CVV.');
        return;
      }
      accountLabel = '•••• ${digits.substring(digits.length - 4)}';
      declineByInput = digits.endsWith('0000');
    } else {
      final digits = _walletPhone.text.replaceAll(RegExp(r'\D'), '');
      if (!RegExp(r'^(03\d{9}|923\d{9})$').hasMatch(digits)) {
        setState(() => _gatewayError = 'Enter a valid $method mobile number (e.g. 03001234567).');
        return;
      }
      accountLabel = '${digits.substring(0, 4)}••••${digits.substring(digits.length - 3)}';
      declineByInput = digits.endsWith('0000');
    }

    setState(() {
      _gatewayError = null;
      _gatewayStage = _GatewayStage.processing;
    });

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    if (_session.simulatePaymentFailure || declineByInput) {
      _session.clearPaymentAuthorization();
      setState(() {
        _gatewayStage = _GatewayStage.failed;
        _gatewayError = method == 'Card'
            ? 'Payment unsuccessful. Your card was declined and no amount was charged.'
            : 'Payment unsuccessful. The $method transaction could not be completed.';
      });
      return;
    }

    final suffix = (DateTime.now().millisecondsSinceEpoch % 900000) + 100000;
    _session.authorizePayment(accountLabel: accountLabel, reference: 'TXN-$suffix');
    setState(() {
      _gatewayStage = _GatewayStage.succeeded;
      _gatewayError = null;
    });
  }

  Widget _gatewaySummaryRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(top: KhaanaSpace.s2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.muted)),
          Text(value, style: KhaanaType.bodySmall.copyWith(fontWeight: FontWeight.w700, color: valueColor ?? KhaanaColors.ink)),
        ],
      ),
    );
  }

  Widget _paymentGateway() {
    final method = _gatewayMethod;
    if (_gatewayStage == _GatewayStage.processing) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KhaanaCard(
          child: Column(children: [
            const SizedBox(height: KhaanaSpace.s3),
            const CircularProgressIndicator(color: KhaanaColors.brand),
            const SizedBox(height: KhaanaSpace.s4),
            Text('Processing $method payment...', style: KhaanaType.title, textAlign: TextAlign.center),
            const SizedBox(height: KhaanaSpace.s2),
            Text(
              'Authorizing Rs ${_session.total} with $method. Please wait.',
              style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KhaanaSpace.s3),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: KhaanaSpace.s3),
          child: KhaanaButton(
            key: const Key('primary-E3-US3-UI2'),
            label: 'Processing payment...',
            loading: true,
            onPressed: () {},
          ),
        ),
      ]);
    }

    if (_gatewayStage == _GatewayStage.succeeded) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KhaanaCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.check_circle, color: KhaanaColors.ok, size: 28),
              const SizedBox(width: KhaanaSpace.s2),
              Expanded(child: Text('Payment successful', style: KhaanaType.title.copyWith(color: KhaanaColors.ok))),
            ]),
            const SizedBox(height: KhaanaSpace.s2),
            Text('Your $method payment of Rs ${_session.total} was confirmed.', style: KhaanaType.body),
            const SizedBox(height: KhaanaSpace.s2),
            const Divider(height: KhaanaSpace.s4, color: KhaanaColors.line),
            _gatewaySummaryRow('Method', '$method (${_session.paymentAccountLabel ?? ''})'),
            _gatewaySummaryRow('Reference', _session.paymentReference ?? ''),
            _gatewaySummaryRow('Amount paid', 'Rs ${_session.total}'),
            _gatewaySummaryRow('Status', 'Successful', valueColor: KhaanaColors.ok),
          ]),
        ),
        _primary('Review order', () => widget.onOpen('E3-US2-UI2')),
      ]);
    }

    if (_gatewayStage == _GatewayStage.failed) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KhaanaCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.cancel, color: KhaanaColors.full, size: 28),
              const SizedBox(width: KhaanaSpace.s2),
              Expanded(child: Text('Payment unsuccessful', style: KhaanaType.title.copyWith(color: KhaanaColors.full))),
            ]),
            const SizedBox(height: KhaanaSpace.s2),
            Text(
              _gatewayError ?? 'Your payment did not go through. Your order has not been placed.',
              style: KhaanaType.body,
            ),
            const SizedBox(height: KhaanaSpace.s2),
            const Divider(height: KhaanaSpace.s4, color: KhaanaColors.line),
            _gatewaySummaryRow('Method', method),
            _gatewaySummaryRow('Amount', 'Rs ${_session.total}'),
            _gatewaySummaryRow('Status', 'Unsuccessful', valueColor: KhaanaColors.full),
          ]),
        ),
        _primary('Try again', () => setState(() {
          _gatewayStage = _GatewayStage.form;
          _gatewayError = null;
        })),
        const SizedBox(height: KhaanaSpace.s2),
        KhaanaButton(
          label: 'Choose another payment method',
          variant: KhaanaButtonVariant.secondary,
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              widget.onOpen('E3-US3-UI1');
            }
          },
        ),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KhaanaCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$method payment', style: KhaanaType.eyebrow),
          const SizedBox(height: KhaanaSpace.s1),
          Text('Rs ${_session.total}', style: KhaanaType.display),
          const SizedBox(height: KhaanaSpace.s1),
          Text('${_session.vendorName} · Slot ${_session.slotLabel}', style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.muted)),
        ]),
      ),
      const SizedBox(height: KhaanaSpace.s3),
      KhaanaCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(method == 'Card' ? 'Card details' : '$method mobile number', style: KhaanaType.heading),
          const SizedBox(height: KhaanaSpace.s3),
          if (method == 'Card') ...[
            TextField(
              key: const Key('gateway-card-holder'),
              controller: _cardHolder,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Cardholder name', hintText: 'Ayesha Khan'),
            ),
            const SizedBox(height: KhaanaSpace.s3),
            TextField(
              key: const Key('gateway-card-number'),
              controller: _cardNumber,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d\s]'))],
              maxLength: 19,
              decoration: const InputDecoration(labelText: 'Card number', hintText: '4242 4242 4242 4242', counterText: ''),
            ),
            const SizedBox(height: KhaanaSpace.s3),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('gateway-card-expiry'),
                  controller: _cardExpiry,
                  keyboardType: TextInputType.datetime,
                  maxLength: 5,
                  decoration: const InputDecoration(labelText: 'Expiry (MM/YY)', hintText: '12/28', counterText: ''),
                ),
              ),
              const SizedBox(width: KhaanaSpace.s3),
              Expanded(
                child: TextField(
                  key: const Key('gateway-card-cvv'),
                  controller: _cardCvv,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'CVV', hintText: '123', counterText: ''),
                ),
              ),
            ]),
          ] else ...[
            TextField(
              key: const Key('gateway-wallet-number'),
              controller: _walletPhone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d+\s-]'))],
              maxLength: 13,
              decoration: InputDecoration(labelText: '$method mobile number', hintText: '03001234567', counterText: ''),
            ),
          ],
          const SizedBox(height: KhaanaSpace.s2),
          Text(
            method == 'Card'
                ? 'Demo gateway: use a card ending in 0000 or toggle below to test an unsuccessful payment.'
                : 'Demo gateway: use a number ending in 0000 or toggle below to test an unsuccessful payment.',
            style: KhaanaType.caption,
          ),
          SwitchListTile(
            key: const Key('gateway-simulate-failure'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Simulate unsuccessful payment'),
            value: _session.simulatePaymentFailure,
            onChanged: _session.setPaymentFailure,
          ),
        ]),
      ),
      if (_gatewayError != null) ...[
        const SizedBox(height: KhaanaSpace.s3),
        Container(
          padding: const EdgeInsets.all(KhaanaSpace.s3),
          decoration: BoxDecoration(
            color: KhaanaColors.cream,
            borderRadius: BorderRadius.circular(KhaanaRadius.button),
            border: Border.all(color: KhaanaColors.full),
          ),
          child: Row(children: [
            const Icon(Icons.error_outline, color: KhaanaColors.full),
            const SizedBox(width: KhaanaSpace.s2),
            Expanded(child: Text(_gatewayError!, style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.full, fontWeight: FontWeight.w600))),
          ]),
        ),
      ],
      _primary('Pay Rs ${_session.total}', _submitGatewayPayment),
    ]);
  }

  Widget _paymentFailedScreen() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KhaanaCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.cancel, color: KhaanaColors.full, size: 28),
            const SizedBox(width: KhaanaSpace.s2),
            Expanded(child: Text('Order not placed', style: KhaanaType.title.copyWith(color: KhaanaColors.full))),
          ]),
          const SizedBox(height: KhaanaSpace.s2),
          const Text('Your payment could not be processed. Try again or choose another payment method.', style: KhaanaType.body),
        ]),
      ),
      _primary('Try again', () => widget.onOpen('E3-US3-UI2')),
      const SizedBox(height: KhaanaSpace.s2),
      KhaanaButton(
        label: 'Choose another method',
        variant: KhaanaButtonVariant.secondary,
        onPressed: () => widget.onOpen('E3-US3-UI1'),
      ),
    ]);
  }

  Widget _review() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${_session.qty} × ${_session.itemName} · ${_session.vendorName}'),
      Text('Slot ${_session.slotLabel} · ${_session.delivery} · ${_session.payment}'),
      if (!_session.isCashOnDelivery && _session.paymentAuthorized)
        Text(
          'Paid via ${_session.payment} (${_session.paymentAccountLabel}) · ${_session.paymentReference}',
          style: KhaanaType.bodySmall.copyWith(color: KhaanaColors.ok, fontWeight: FontWeight.w700),
        ),
      Text('Food Rs ${_session.food}'),
      Text('Delivery Rs ${_session.deliveryFee}'),
      if (_session.discount > 0) Text('Discount − Rs ${_session.discount}', style: KhaanaType.body.copyWith(color: KhaanaColors.ok)),
      Text('Total Rs ${_session.total}', style: KhaanaType.title),
      _primary('Place order', _place),
    ]);
  }

  Widget _placed() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_session.orderId == null ? 'No order has been placed from this session.' : 'Order ${_session.orderId}'),
      if (_session.orderCode != null) Text('Delivery code ${_session.orderCode}'),
      Text('Total Rs ${_session.total} · ${_session.payment}'),
      _primary('Track order', () => widget.onOpen('E17-US1-UI1')),
    ]);
  }

  Widget _orderList(Map<String, dynamic> data) {
    final orders = ((data['orders'] as List?) ?? []).whereType<Map>().toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (orders.isEmpty) const Text('No orders yet.'),
      for (final order in orders)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${order['id']}'),
          subtitle: Text('${orderStage(order['status'])} · Rs ${order['total']}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            _session.rememberOrder(order);
            widget.onOpen('E17-US1-UI1');
          },
        ),
      _primary('Refresh orders', _load),
    ]);
  }

  List<Widget> _vendorCards(Map<String, dynamic> data) {
    final vendors = ((data['vendors'] as List?) ?? []).cast<Map>();
    return [
      for (final vendor in vendors)
        ListTile(
          title: Text('${vendor['name']}'),
          subtitle: Text('${vendor['cuisine']} · ${vendor['area']} · ${vendor['open'] == true ? 'Open' : 'Closed'} · ${kitchenPace(vendor['intakePercent'])}'),
          onTap: vendor['open'] == true ? () => widget.onOpen('E3-US1-UI2') : null,
        ),
    ];
  }

  List<Widget> _clauseFields() {
    return [
      for (final clause in widget.spec.clauses)
        if (plainCopy(clause).isNotEmpty)
          Padding(
                padding: const EdgeInsets.only(bottom: KhaanaSpace.s2),
            child: TextField(controller: _fields[clause], decoration: InputDecoration(labelText: plainCopy(clause))),
          ),
    ];
  }

  Widget _card(String title, List<Widget> children) {
    return KhaanaCard(padding: const EdgeInsets.all(KhaanaSpace.s3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: KhaanaType.heading), ...children]));
  }

  Widget _stat(String label, String value) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(KhaanaSpace.s3),
      decoration: BoxDecoration(color: KhaanaColors.white, borderRadius: BorderRadius.circular(KhaanaRadius.button), border: Border.all(color: KhaanaColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: KhaanaType.caption), Text(value, style: KhaanaType.price)]),
    );
  }

  Widget _primary(String label, FutureOr<void> Function() onPressed) {
    final tall = widget.spec.role == 'rider';
    return Padding(
      padding: const EdgeInsets.only(top: KhaanaSpace.s3),
      child: KhaanaButton(
        key: Key('primary-${widget.spec.id}'),
        label: label,
        tall: tall,
        onPressed: () { onPressed(); },
      ),
    );
  }
}

String _homeFor(String role) {
  return switch (role) { 'rider' => 'E13-US2-UI2', 'vendor' => 'E7-US3-UI1', 'admin' => 'E20-US4-UI1', _ => 'E3-US1-UI1' };
}

String kitchenPace(Object? percent, [Object? band]) {
  final named = band?.toString().toLowerCase();
  if (named == 'full') return 'Full';
  if (named == 'limited' || named == 'busy') return 'Busy';
  if (named == 'available' || named == 'quiet') return 'Quiet';
  final value = percent is num ? percent.toDouble() : double.tryParse('${percent ?? ''}') ?? 0;
  if (value >= 85) return 'Full';
  if (value >= 60) return 'Busy';
  return 'Quiet';
}

String plainCopy(String raw) {
  return raw
      .replaceAll(RegExp(r'\s*\([^)]*\b(?:AC\d+|E\d+-US\d+(?:-UI\d+)?)[^)]*\)'), '')
      .replaceAll(RegExp(r'\bE\d+-US\d+(?:-UI\d+)?\b'), '')
      .replaceAll(RegExp(r'\bAC\d+\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s+([,.;:])'), '')
      .trim();
}
