import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../services/services.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: state.devices.isEmpty
          ? const Center(child: Text('لا توجد أجهزة. اضغط + لإضافة منظومة.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.devices.length,
              itemBuilder: (_, i) {
                final d = state.devices[i];
                return Card(
                    child: ListTile(
                  leading: const Icon(Icons.solar_power,
                      color: AppColors.primary, size: 32),
                  title: Text(d.deviceName,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${d.serialNumber} • ${d.city}\n${d.panelCount} لوح × ${d.panelCapacity}W • ${d.mode.label}'),
                  isThreeLine: true,
                  trailing: Icon(Icons.circle,
                      size: 12,
                      color:
                          d.connected ? AppColors.success : AppColors.danger),
                  selected: state.selected?.deviceId == d.deviceId,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              DeviceDetailsScreen(deviceId: d.deviceId))),
                ));
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddDeviceScreen())),
        icon: const Icon(Icons.add),
        label: const Text('إضافة منظومة'),
      ),
    );
  }
}

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مسح رمز QR')),
        body: MobileScanner(onDetect: (capture) {
          final value = capture.barcodes.firstOrNull?.rawValue;
          if (value != null) Navigator.pop(context, value);
        }),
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
  double? _lat, _lng;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(
                widget.existing == null ? 'إضافة منظومة' : 'تعديل المنظومة')),
        body: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Row(children: [
                Expanded(
                    child: TextFormField(
                        controller: _serial,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'أدخل الرقم التسلسلي'
                            : null,
                        decoration: const InputDecoration(
                            labelText: 'الرقم التسلسلي Serial Number'))),
                IconButton(
                    icon: const Icon(Icons.qr_code_scanner, size: 30),
                    onPressed: () async {
                      final value = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const QrScannerScreen()));
                      if (value != null) setState(() => _serial.text = value);
                    }),
              ]),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _name,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'أدخل اسم المنظومة'
                      : null,
                  decoration: const InputDecoration(labelText: 'اسم المنظومة')),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _city,
                  decoration: const InputDecoration(labelText: 'المدينة')),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: TextFormField(
                        controller: _panels,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'عدد الألواح'))),
                const SizedBox(width: 12),
                Expanded(
                    child: TextFormField(
                        controller: _capacity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'قدرة اللوح (W)'))),
              ]),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.my_location),
                label: Text(_lat == null
                    ? 'تحديد الموقع الجغرافي'
                    : 'الموقع: $_lat, $_lng'),
                onPressed: () async {
                  final pos = await LocationService().current();
                  if (!context.mounted) return;
                  if (pos == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('تعذر تحديد الموقع. فعّل إذن الموقع.')));
                  } else {
                    setState(() {
                      _lat = pos.latitude;
                      _lng = pos.longitude;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                  onPressed: () async {
                    if (!_form.currentState!.validate()) return;
                    final state = context.read<AppState>();
                    final device = SolarDevice(
                      deviceId: widget.existing?.deviceId ??
                          'dev-${DateTime.now().millisecondsSinceEpoch}',
                      serialNumber: _serial.text.trim(),
                      deviceName: _name.text.trim(),
                      ownerId: state.user?.uid ?? '',
                      city: _city.text.trim(),
                      latitude: _lat ?? widget.existing?.latitude,
                      longitude: _lng ?? widget.existing?.longitude,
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
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(widget.existing == null
                      ? 'حفظ المنظومة'
                      : 'حفظ التعديلات')),
            ])),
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
    if (device == null)
      return const Scaffold(body: Center(child: Text('الجهاز غير موجود')));
    final canManage = state.user?.role.canManageDevices ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الجهاز'), actions: [
        IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AddDeviceScreen(existing: device)))),
        if (canManage)
          IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                if (await confirmAction(context, 'حذف الجهاز',
                    'سيتم حذف ${device.deviceName} نهائياً. متابعة؟')) {
                  await state.deleteDevice(device.deviceId);
                  if (context.mounted) Navigator.pop(context);
                }
              }),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(device.deviceName,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _row('الرقم التسلسلي', device.serialNumber),
                      _row('المدينة', device.city),
                      _row('الألواح',
                          '${device.panelCount} × ${device.panelCapacity}W = ${device.totalCapacityKw.toStringAsFixed(2)} kWp'),
                      _row('الحالة', device.connected ? 'متصل' : 'غير متصل'),
                      _row('وضع التشغيل', device.mode.label),
                      _row('آخر ظهور', device.lastSeen?.toString() ?? '—'),
                      _row(
                          'الموقع',
                          device.latitude == null
                              ? 'غير محدد'
                              : '${device.latitude}, ${device.longitude}'),
                    ]))),
        const SizedBox(height: 14),
        FilledButton.icon(
            icon: const Icon(Icons.dashboard),
            label: const Text('تعيين كمنظومة نشطة'),
            onPressed: () {
              state.selectDevice(device.deviceId);
              Navigator.pop(context);
            }),
      ]),
    );
  }

  Widget _row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(child: Text(k, style: const TextStyle(color: Colors.grey))),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600))
      ]));
}
