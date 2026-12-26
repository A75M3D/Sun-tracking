import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../services/services.dart';
import '../dashboard/dashboard_screen.dart' show fmt;
import '../../core/l10n.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final phone = Responsive.isPhone(context);
    return Scaffold(
      body: ListView(padding: Responsive.pagePadding(context), children: [
        PageHeader(
          eyebrow: 'المنظومات'.tr,
          title: 'أجهزتي'.tr,
          subtitle:
              '${state.devices.length} منظومة تتبع شمسي مرتبطة بحسابك.'.tr,
          trailing: phone
              ? null
              : FilledButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AddDeviceScreen())),
                  icon: const Icon(Icons.add),
                  label: Text('إضافة منظومة'.tr),
                ),
        ),
        if (state.devices.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: EmptyState(
              icon: Icons.solar_power_outlined,
              title: 'لا توجد أجهزة'.tr,
              message: 'أضف أول منظومة تتبع شمسي لبدء المراقبة والتحكم.'.tr,
              actionLabel: 'إضافة منظومة'.tr,
              onAction: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AddDeviceScreen())),
            ),
          )
        else
          AdaptiveGrid(
            minTileWidth: 330,
            tileHeight: 196,
            maxColumns: 3,
            spacing: 16,
            children: [
              for (final d in state.devices)
                _DeviceCard(
                  device: d,
                  selected: state.selected?.deviceId == d.deviceId,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              DeviceDetailsScreen(deviceId: d.deviceId))),
                ),
            ],
          ),
        const SizedBox(height: 80),
      ]),
      floatingActionButton: phone
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AddDeviceScreen())),
              icon: const Icon(Icons.add),
              label: Text('إضافة منظومة'.tr),
            )
          : null,
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard(
      {required this.device, required this.selected, required this.onTap});
  final SolarDevice device;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(18),
        borderColor: selected ? AppColors.primary : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconBadge(icon: Icons.solar_power_outlined, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((device.deviceName).tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(device.serialNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            device.connected ? StatusPill.online() : StatusPill.offline(),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _Spec(
                    label: 'القدرة'.tr,
                    value: '${fmt(device.totalCapacityKw, 2)} kWp')),
            Expanded(
                child: _Spec(
                    label: 'الألواح'.tr,
                    value:
                        '${device.panelCount} × ${fmt(device.panelCapacity, 0)}W')),
            Expanded(
                child: _Spec(
                    label: 'المدينة'.tr,
                    value: device.city.isEmpty ? '—' : device.city.tr)),
          ]),
          const Spacer(),
          Row(children: [
            Chip(
              avatar: const Icon(Icons.settings_suggest_outlined, size: 16),
              label: Text(device.mode.label),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            if (selected)
              StatusPill(
                  label: 'المنظومة النشطة'.tr, color: AppColors.primaryDark)
            else
              Icon(Icons.arrow_forward_ios,
                  size: 16, color: context.mutedColor),
          ]),
        ]),
      );
}

class _Spec extends StatelessWidget {
  const _Spec({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text('مسح رمز QR'.tr, style: TextStyle(color: Colors.white)),
        ),
        body: Stack(fit: StackFit.expand, children: [
          MobileScanner(onDetect: (capture) {
            final value = capture.barcodes.firstOrNull?.rawValue;
            if (value != null) Navigator.pop(context, value);
          }),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
          Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: Text('وجّه الكاميرا نحو رمز QR على صندوق التحكم'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ),
        ]),
      );
}

class AddDeviceScreen extends StatefulWidget {
  const AddDeviceScreen({super.key, this.existing});
  final SolarDevice? existing;
  @override
  State<AddDeviceScreen> createState() => _AddDeviceScreenState();
}

class _AddDeviceScreenState extends State<AddDeviceScreen> {
  final _form = GlobalKey<FormState>();
  late final _serial =
      TextEditingController(text: widget.existing?.serialNumber ?? '');
  late final _name =
      TextEditingController(text: widget.existing?.deviceName ?? '');
  late final _city = TextEditingController(text: widget.existing?.city ?? '');
  late final _panels =
      TextEditingController(text: '${widget.existing?.panelCount ?? 12}');
  late final _capacity =
      TextEditingController(text: '${widget.existing?.panelCapacity ?? 550}');
  late final _latController = TextEditingController(
      text: widget.existing?.latitude?.toStringAsFixed(5) ?? '');
  late final _lngController = TextEditingController(
      text: widget.existing?.longitude?.toStringAsFixed(5) ?? '');
  bool _busy = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    // Automatic location: ask the browser/device once when this screen is
    // opened (only when no coordinates are already saved). Manual entry
    // below is a fallback, never the primary path.
    if (kIsWeb && widget.existing?.latitude == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _detectLocation(auto: true);
      });
    }
  }

  Future<void> _detectLocation({bool auto = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final result = await LocationService().current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (!result.ok) {
      showAppSnack(context, result.message, error: true);
      return;
    }
    setState(() {
      _latController.text = result.position!.latitude.toStringAsFixed(5);
      _lngController.text = result.position!.longitude.toStringAsFixed(5);
    });
    if (!auto) showAppSnack(context, 'تم تحديد الموقع بنجاح'.tr);
  }

  @override
  void dispose() {
    for (final c in [
      _serial,
      _name,
      _city,
      _panels,
      _capacity,
      _latController,
      _lngController
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final state = context.read<AppState>();
    final device = SolarDevice(
      deviceId: widget.existing?.deviceId ??
          'dev-${DateTime.now().millisecondsSinceEpoch}',
      serialNumber: _serial.text.trim(),
      deviceName: _name.text.trim(),
      ownerId: state.user?.uid ?? '',
      city: _city.text.trim(),
      latitude: double.tryParse(_latController.text.trim()),
      longitude: double.tryParse(_lngController.text.trim()),
      panelCount: int.tryParse(_panels.text) ?? 0,
      panelCapacity: double.tryParse(_capacity.text) ?? 0,
      connected: widget.existing?.connected ?? false,
      mode: widget.existing?.mode ?? OperatingMode.automatic,
      lastSeen: widget.existing?.lastSeen,
    );
    if (widget.existing == null) {
      await state.addDevice(device);
    } else {
      await state.updateDevice(device);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(widget.existing == null
                ? 'إضافة منظومة'.tr
                : 'تعديل المنظومة'.tr)),
        body: Form(
          key: _form,
          child: ResponsivePage(
            maxWidth: 760,
            child:
                ListView(padding: Responsive.pagePadding(context), children: [
              PageHeader(
                title: widget.existing == null
                    ? 'منظومة جديدة'.tr
                    : 'تعديل المنظومة'.tr,
                subtitle:
                    'أدخل بيانات صندوق التحكم والألواح كما هي على الملصق.'.tr,
              ),
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                  controller: _serial,
                                  textDirection: TextDirection.ltr,
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'أدخل الرقم التسلسلي'.tr
                                          : null,
                                  decoration: InputDecoration(
                                      labelText: 'الرقم التسلسلي'.tr,
                                      hintText: 'ATTILA-XXXX-000',
                                      prefixIcon:
                                          Icon(Icons.qr_code_2_outlined))),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 56,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.qr_code_scanner),
                                label: Text('مسح'.tr),
                                onPressed: () async {
                                  final value = await Navigator.push<String>(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const QrScannerScreen()));
                                  if (value != null) {
                                    setState(() => _serial.text = value);
                                  }
                                },
                              ),
                            ),
                          ]),
                      const SizedBox(height: 16),
                      TextFormField(
                          controller: _name,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'أدخل اسم المنظومة'.tr
                              : null,
                          decoration: InputDecoration(
                              labelText: 'اسم المنظومة'.tr,
                              prefixIcon: Icon(Icons.solar_power_outlined))),
                      const SizedBox(height: 16),
                      TextFormField(
                          controller: _city,
                          decoration: InputDecoration(
                              labelText: 'المدينة'.tr,
                              prefixIcon: Icon(Icons.location_city_outlined))),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                            child: TextFormField(
                                controller: _panels,
                                keyboardType: TextInputType.number,
                                validator: (v) {
                                  final n = int.tryParse(v ?? '');
                                  return (n == null || n <= 0 || n > 10000)
                                      ? 'عدد صحيح (1–10000)'.tr
                                      : null;
                                },
                                decoration: InputDecoration(
                                    labelText: 'عدد الألواح'.tr,
                                    prefixIcon:
                                        Icon(Icons.grid_view_outlined)))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: TextFormField(
                                controller: _capacity,
                                keyboardType: TextInputType.number,
                                validator: (v) {
                                  final n = double.tryParse(v ?? '');
                                  return (n == null || n <= 0 || n > 2000)
                                      ? 'قدرة صحيحة (1–2000)'.tr
                                      : null;
                                },
                                decoration: InputDecoration(
                                    labelText: 'قدرة اللوح (W)'.tr,
                                    prefixIcon: Icon(Icons.bolt_outlined)))),
                      ]),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        icon: _locating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.4))
                            : const Icon(Icons.my_location_outlined),
                        label: Text(_locating
                            ? 'جارٍ تحديد الموقع…'.tr
                            : 'تحديد الموقع الجغرافي'.tr),
                        onPressed: _locating ? null : () => _detectLocation(),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text('أو أدخل الإحداثيات يدوياً'.tr,
                            style: Theme.of(context).textTheme.titleSmall),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: TextFormField(
                                controller: _latController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true, signed: true),
                                textDirection: TextDirection.ltr,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty)
                                    return null;
                                  final n = double.tryParse(v.trim());
                                  return (n == null || n < -90 || n > 90)
                                      ? 'قيمة بين -90 و90'.tr
                                      : null;
                                },
                                decoration: InputDecoration(
                                    labelText: 'خط العرض'.tr,
                                    hintText: '15.50070',
                                    prefixIcon: Icon(Icons.explore_outlined)))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: TextFormField(
                                controller: _lngController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true, signed: true),
                                textDirection: TextDirection.ltr,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty)
                                    return null;
                                  final n = double.tryParse(v.trim());
                                  return (n == null || n < -180 || n > 180)
                                      ? 'قيمة بين -180 و180'.tr
                                      : null;
                                },
                                decoration: InputDecoration(
                                    labelText: 'خط الطول'.tr,
                                    hintText: '32.55990',
                                    prefixIcon: Icon(Icons.explore_outlined)))),
                      ]),
                    ]),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.6, color: AppColors.navy))
                    : const Icon(Icons.save_outlined),
                label: Text(widget.existing == null
                    ? 'حفظ المنظومة'.tr
                    : 'حفظ التعديلات'.tr),
              ),
            ]),
          ),
        ),
      );
}

class DeviceDetailsScreen extends StatelessWidget {
  const DeviceDetailsScreen({super.key, required this.deviceId});
  final String deviceId;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final device =
        state.devices.where((d) => d.deviceId == deviceId).firstOrNull;
    if (device == null) {
      return Scaffold(
        appBar: AppBar(title: Text('تفاصيل الجهاز'.tr)),
        body: EmptyState(
            icon: Icons.search_off_outlined, title: 'الجهاز غير موجود'.tr),
      );
    }
    final canManage = state.user?.role.canManageDevices ?? false;
    final isActive = state.selected?.deviceId == device.deviceId;
    return Scaffold(
      appBar: AppBar(title: Text('تفاصيل الجهاز'.tr), actions: [
        IconButton(
            tooltip: 'تعديل'.tr,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AddDeviceScreen(existing: device)))),
        if (canManage)
          IconButton(
              tooltip: 'حذف'.tr,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmAction(context, 'حذف الجهاز'.tr,
                    'سيتم حذف ${device.deviceName} نهائياً. متابعة؟'.tr,
                    confirmLabel: 'حذف'.tr, danger: true)) {
                  await state.deleteDevice(device.deviceId);
                  if (context.mounted) Navigator.pop(context);
                }
              }),
      ]),
      body: ResponsivePage(
        maxWidth: 900,
        child: ListView(padding: Responsive.pagePadding(context), children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.solar_power_outlined,
                    color: Color(0xFFFBBF24), size: 38),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((device.deviceName).tr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800)),
                      Text(
                          '${device.city.tr} • ${fmt(device.totalCapacityKw, 2)} kWp',
                          style: const TextStyle(color: Colors.white70)),
                    ]),
              ),
              device.connected
                  ? StatusPill.online(onDark: true)
                  : StatusPill.offline(onDark: true),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(children: [
              InfoRow(
                  icon: Icons.qr_code_2_outlined,
                  label: 'الرقم التسلسلي'.tr,
                  value: device.serialNumber),
              const Divider(),
              InfoRow(
                  icon: Icons.location_city_outlined,
                  label: 'المدينة'.tr,
                  value: device.city.isEmpty ? '—' : device.city.tr),
              const Divider(),
              InfoRow(
                  icon: Icons.grid_view_outlined,
                  label: 'الألواح'.tr,
                  value:
                      '${device.panelCount} × ${fmt(device.panelCapacity, 0)}W'),
              const Divider(),
              InfoRow(
                  icon: Icons.bolt_outlined,
                  label: 'القدرة الكلية'.tr,
                  value: '${fmt(device.totalCapacityKw, 2)} kWp'),
              const Divider(),
              InfoRow(
                  icon: Icons.settings_suggest_outlined,
                  label: 'وضع التشغيل'.tr,
                  value: device.mode.label),
              const Divider(),
              InfoRow(
                  icon: Icons.schedule_outlined,
                  label: 'آخر ظهور'.tr,
                  value: device.lastSeen == null
                      ? '—'
                      : DateFormat('yyyy-MM-dd HH:mm')
                          .format(device.lastSeen!)),
              const Divider(),
              InfoRow(
                  icon: Icons.place_outlined,
                  label: 'الموقع'.tr,
                  value: device.latitude == null
                      ? 'غير محدد'.tr
                      : '${device.latitude!.toStringAsFixed(5)}, ${device.longitude!.toStringAsFixed(5)}'),
            ]),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            icon: Icon(isActive
                ? Icons.check_circle_outline
                : Icons.dashboard_outlined),
            label: Text(isActive
                ? 'هذه هي المنظومة النشطة'.tr
                : 'تعيين كمنظومة نشطة'.tr),
            onPressed: isActive
                ? null
                : () {
                    state.selectDevice(device.deviceId);
                    Navigator.pop(context);
                  },
          ),
        ]),
      ),
    );
  }
}
