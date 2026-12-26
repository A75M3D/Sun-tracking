import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../dashboard/dashboard_screen.dart' show fmt;
import '../../core/l10n.dart';

/// Full admin console. Real Firestore data for verified admins;
/// clearly-labelled simulation inside a demo session. Never mixed.
class AdminScreen extends StatefulWidget {
  AdminScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late int _tab = widget.initialTab;
  static List<(IconData, String)> get _tabs => [
    (Icons.dashboard_outlined, 'نظرة عامة'.tr),
    (Icons.people_outline, 'المستخدمون'.tr),
    (Icons.solar_power_outlined, 'الأجهزة'.tr),
    (Icons.precision_manufacturing_outlined, 'الأوامر'.tr),
    (Icons.notifications_outlined, 'التنبيهات'.tr),
    (Icons.bar_chart_outlined, 'الإحصائيات'.tr),
    (Icons.settings_outlined, 'الإعدادات'.tr),
    (Icons.history_outlined, 'سجل النشاط'.tr),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<AppState>().loadAdmin());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.isAdmin) {
      return EmptyState(
        icon: Icons.lock_outline,
        title: 'منطقة الأدمن فقط'.tr,
        message: 'هذه اللوحة متاحة لحسابات الإدارة المؤكدة البريد فقط.'.tr,
      );
    }
    final desktop = Responsive.isDesktop(context);
    final body = switch (_tab) {
      0 => _Overview(state: state, goTab: (i) => setState(() => _tab = i)),
      1 => _Users(state: state),
      2 => _Devices(state: state),
      3 => _Commands(state: state),
      4 => _Alerts(state: state),
      5 => _Stats(state: state),
      6 => _AdminSettings(state: state),
      _ => _Activity(state: state),
    };
    return Column(children: [
      Padding(
        padding: Responsive.pagePadding(context).copyWith(bottom: 0),
        child: Column(children: [
          PageHeader(
            eyebrow: 'ATTILA Admin',
            title: 'لوحة تحكم الأدمن'.tr,
            subtitle: state.adminSimulated
                ? 'وضع محاكاة موسوم — البيانات ليست حقيقية.'.tr
                : 'مراقبة المنصة وإدارتها من بيانات Firestore الحقيقية.'.tr,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              StatusPill(
                label: state.adminSimulated ? 'محاكاة'.tr : 'بيانات حقيقية'.tr,
                color: state.adminSimulated
                    ? AppColors.primaryDark
                    : AppColors.success,
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'تحديث'.tr,
                onPressed: () => state.loadAdmin(force: true),
                icon: const Icon(Icons.refresh_outlined),
              ),
            ]),
          ),
          if (state.adminSimulated)
            InfoBanner(
              title: 'بيانات محاكاة'.tr,
              message:
                  'أنت داخل جلسة تجريبية؛ كل ما هنا عيّنة موسومة لعرض اللوحة، ولا يمثل مستخدمين أو أجهزة حقيقية.'.tr,
            ),
        ]),
      ),
      if (!desktop)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(children: [
            for (var i = 0; i < _tabs.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Icon(_tabs[i].$1, size: 17),
                  label: Text(_tabs[i].$2),
                  selected: _tab == i,
                  selectedColor: AppColors.primarySoft,
                  side: BorderSide(
                      color:
                          _tab == i ? AppColors.primary : context.borderColor),
                  onSelected: (_) => setState(() => _tab = i),
                ),
              ),
          ]),
        ),
      Expanded(
        child: desktop
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 230,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 0, 16),
                    child: AppCard(
                      padding: const EdgeInsets.all(10),
                      child: Column(children: [
                        for (var i = 0; i < _tabs.length; i++)
                          ListTile(
                            dense: true,
                            leading: Icon(_tabs[i].$1,
                                color:
                                    _tab == i ? AppColors.primaryDark : null),
                            title: Text(_tabs[i].$2),
                            selected: _tab == i,
                            selectedTileColor: AppColors.primarySoft,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            onTap: () => setState(() => _tab = i),
                          ),
                      ]),
                    ),
                  ),
                ),
                Expanded(child: _AdminBody(state: state, child: body)),
              ])
            : _AdminBody(state: state, child: body),
      ),
    ]);
  }
}

class _AdminBody extends StatelessWidget {
  const _AdminBody({required this.state, required this.child});
  final AppState state;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (state.adminLoading && !state.adminLoaded) {
      return LoadingState(message: 'جارٍ تحميل بيانات المنصة…'.tr);
    }
    if (state.adminError != null) {
      return ErrorState(
          message: state.adminError!,
          onRetry: () => state.loadAdmin(force: true));
    }
    return ListView(
      padding: Responsive.pagePadding(context),
      children: [child, const SizedBox(height: 24)],
    );
  }
}

List<Widget> _kpis(AppState s) => [
      MetricCard(
          title: 'المستخدمون'.tr,
          value: '${s.adminUsers.length}',
          icon: Icons.people_outline,
          caption: '${s.adminUsers.where((u) => u.emailVerified).length} مؤكد'.tr),
      MetricCard(
          title: 'الأجهزة'.tr,
          value: '${s.adminDevices.length}',
          icon: Icons.solar_power_outlined,
          caption: '${s.adminDevices.where((d) => d.connected).length} متصل'.tr,
          color: AppColors.success),
      MetricCard(
          title: 'الأوامر'.tr,
          value: '${s.adminCommands.length}',
          icon: Icons.precision_manufacturing_outlined,
          color: AppColors.info),
      MetricCard(
          title: 'تنبيهات نشطة'.tr,
          value: '${s.adminAlerts.where((a) => a.status == 'active').length}',
          icon: Icons.notifications_outlined,
          color: AppColors.danger),
    ];

class _Overview extends StatelessWidget {
  const _Overview({required this.state, required this.goTab});
  final AppState state;
  final ValueChanged<int> goTab;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveGrid(
              phoneColumns: 2,
              minTileWidth: 210,
              tileHeight: 150,
              children: _kpis(state)),
          SectionTitle('حالة المنصة'.tr),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(children: [
              InfoRow(
                  icon: Icons.cloud_outlined,
                  label: 'Firebase',
                  value: state.cloudReady ? 'مربوط'.tr : 'غير مربوط'.tr,
                  valueColor: state.cloudReady
                      ? AppColors.success
                      : AppColors.primaryDark),
              const Divider(),
              InfoRow(
                  icon: Icons.mark_email_read_outlined,
                  label: 'حسابات بانتظار تأكيد البريد'.tr,
                  value:
                      '${state.adminUsers.where((u) => !u.emailVerified).length}'),
              const Divider(),
              InfoRow(
                  icon: Icons.power_outlined,
                  label: 'وضع الصيانة'.tr,
                  value: state.adminSettings['maintenanceMode'] == true
                      ? 'مفعّل'.tr
                      : 'غير مفعّل'.tr),
              const Divider(),
              InfoRow(
                  icon: Icons.bolt_outlined,
                  label: 'قدرة الأجهزة الكلية'.tr,
                  value:
                      '${fmt(state.adminDevices.fold(0.0, (a, d) => a + d.totalCapacityKw), 2)} kWp'),
            ]),
          ),
          SectionTitle('أحدث النشاط'.tr),
          if (state.adminActivity.isEmpty)
            AppCard(child: Text('لا نشاط مسجل بعد.'.tr))
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Column(children: [
                for (final e in state.adminActivity.take(5))
                  _ActivityRow(entry: e),
              ]),
            ),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FilledButton.icon(
                onPressed: () => goTab(1),
                icon: const Icon(Icons.people_outline),
                label: Text('إدارة المستخدمين'.tr)),
            OutlinedButton.icon(
                onPressed: () => goTab(2),
                icon: const Icon(Icons.solar_power_outlined),
                label: Text('الأجهزة'.tr)),
            OutlinedButton.icon(
                onPressed: () => goTab(7),
                icon: const Icon(Icons.history_outlined),
                label: Text('سجل النشاط'.tr)),
          ]),
        ],
      );
}

class _Users extends StatefulWidget {
  const _Users({required this.state});
  final AppState state;
  @override
  State<_Users> createState() => _UsersState();
}

class _UsersState extends State<_Users> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final users = widget.state.adminUsers.where((u) {
      final q = _query.trim().toLowerCase();
      return q.isEmpty ||
          u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.contains(q);
    }).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          labelText: 'بحث بالاسم أو البريد أو الهاتف'.tr,
          prefixIcon: Icon(Icons.search_outlined),
        ),
      ),
      const SizedBox(height: 16),
      if (users.isEmpty)
        AppCard(child: Text('لا مستخدمين مطابقين.'.tr))
      else
        for (final u in users) ...[
          AppCard(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(builder: (context, c) {
              final info = Row(children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                      u.fullName.trim().isEmpty
                          ? '؟'.tr
                          : u.fullName.trim().characters.first,
                      style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.fullName.isEmpty ? 'بدون اسم'.tr : u.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall),
                        Text(u.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          StatusPill(
                              label: u.emailVerified
                                  ? 'بريد مؤكد'.tr
                                  : 'بانتظار التأكيد'.tr,
                              color: u.emailVerified
                                  ? AppColors.success
                                  : AppColors.primaryDark),
                          StatusPill(
                              label: u.isActive ? 'نشط'.tr : 'معطل'.tr,
                              color: u.isActive
                                  ? AppColors.success
                                  : AppColors.danger),
                        ]),
                      ]),
                ),
              ]);
              final controls = Row(mainAxisSize: MainAxisSize.min, children: [
                DropdownButton<UserRole>(
                  value: u.role,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final r in UserRole.values)
                      DropdownMenuItem(value: r, child: Text(r.label)),
                  ],
                  onChanged: (role) async {
                    if (role == null || role == u.role) return;
                    if (!await confirmAction(context, 'تغيير الدور'.tr,
                        'تعيين دور «${role.label}» للمستخدم ${u.email}؟'.tr)) {
                      return;
                    }
                    final error =
                        await widget.state.adminUpdateUser(u, role: role);
                    if (context.mounted && error != null) {
                      showAppSnack(context, error, error: true);
                    }
                  },
                ),
                const SizedBox(width: 8),
                Switch(
                  value: u.isActive,
                  onChanged: (v) async {
                    if (!await confirmAction(
                        context,
                        v ? 'تفعيل الحساب'.tr : 'تعطيل الحساب'.tr,
                        '${v ? 'تفعيل'.tr : 'تعطيل'.tr} حساب ${u.email}؟',
                        danger: !v)) {
                      return;
                    }
                    final error =
                        await widget.state.adminUpdateUser(u, isActive: v);
                    if (context.mounted && error != null) {
                      showAppSnack(context, error, error: true);
                    }
                  },
                ),
              ]);
              if (c.maxWidth < 560) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      info,
                      const SizedBox(height: 12),
                      Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: controls),
                    ]);
              }
              return Row(children: [Expanded(child: info), controls]);
            }),
          ),
          const SizedBox(height: 12),
        ],
    ]);
  }
}

class _Devices extends StatelessWidget {
  const _Devices({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    if (state.adminDevices.isEmpty) {
      return AppCard(child: Text('لا أجهزة مسجلة في المنصة.'.tr));
    }
    return AdaptiveGrid(
      minTileWidth: 320,
      tileHeight: 168,
      maxColumns: 3,
      children: [
        for (final d in state.adminDevices)
          AppCard(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const IconBadge(icon: Icons.solar_power_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((d.deviceName).tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall),
                        Text('${d.serialNumber} • ${d.city.tr}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                      ]),
                ),
                d.connected ? StatusPill.online() : StatusPill.offline(),
              ]),
              const Spacer(),
              Text(
                  '${fmt(d.totalCapacityKw, 2)} kWp • ${d.panelCount} لوح • ${d.mode.label}'.tr,
                  style: Theme.of(context).textTheme.bodyMedium),
              Text('المالك: ${d.ownerId}'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
      ],
    );
  }
}

class _Commands extends StatelessWidget {
  const _Commands({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    if (state.adminCommands.isEmpty) {
      return AppCard(child: Text('لا أوامر مسجلة.'.tr));
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(children: [
        for (var i = 0; i < state.adminCommands.length; i++) ...[
          if (i > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              IconBadge(
                icon: state.adminCommands[i].status == 'failed'
                    ? Icons.error_outline
                    : Icons.check_circle_outline,
                color: state.adminCommands[i].status == 'failed'
                    ? AppColors.danger
                    : AppColors.success,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.adminCommands[i].type.label,
                          style: Theme.of(context).textTheme.titleSmall),
                      Text(
                          '${state.adminCommands[i].deviceId} • ${DateFormat('yyyy-MM-dd HH:mm').format(state.adminCommands[i].createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall),
                    ]),
              ),
              StatusPill(
                label: state.adminCommands[i].simulated
                    ? 'محاكاة'.tr
                    : state.adminCommands[i].status,
                color: state.adminCommands[i].simulated
                    ? AppColors.primaryDark
                    : AppColors.success,
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Alerts extends StatelessWidget {
  const _Alerts({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    if (state.adminAlerts.isEmpty) {
      return AppCard(child: Text('لا تنبيهات في المنصة.'.tr));
    }
    return Column(children: [
      for (final a in state.adminAlerts) ...[
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            IconBadge(
              icon: Icons.warning_amber_outlined,
              color: switch (a.severity) {
                'critical' => AppColors.danger,
                'warning' => AppColors.primaryDark,
                _ => AppColors.info,
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.description,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text(
                        '${a.deviceId} • ${DateFormat('yyyy-MM-dd HH:mm').format(a.createdAt)}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            StatusPill(
                label: a.status == 'active' ? 'نشط'.tr : a.status,
                color: a.status == 'active'
                    ? AppColors.danger
                    : AppColors.success),
          ]),
        ),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final roles = [
      for (final r in UserRole.values)
        state.adminUsers.where((u) => u.role == r).length.toDouble()
    ];
    final maxRole = roles.fold(1.0, (a, b) => a > b ? a : b);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AdaptiveGrid(
          phoneColumns: 2,
          minTileWidth: 210,
          tileHeight: 150,
          children: _kpis(state)),
      SectionTitle('المستخدمون حسب الدور'.tr),
      AppCard(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          height: 240,
          child: BarChart(BarChartData(
            maxY: maxRole + 1,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: context.borderColor, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  interval: 1,
                  getTitlesWidget: (v, _) => Text('${v.toInt()}',
                      style:
                          TextStyle(color: context.mutedColor, fontSize: 11)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (v, _) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(UserRole.values[v.toInt()].label,
                        style: TextStyle(
                            color: context.mutedColor, fontSize: 11.5)),
                  ),
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            barGroups: [
              for (var i = 0; i < roles.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: roles[i],
                    width: 34,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [AppColors.primaryDark, Color(0xFFFBBF24)],
                    ),
                  )
                ])
            ],
          )),
        ),
      ),
      SectionTitle('ملخص'.tr),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(children: [
          InfoRow(
              icon: Icons.mark_email_read_outlined,
              label: 'نسبة البريد المؤكد'.tr,
              value: state.adminUsers.isEmpty
                  ? '—'
                  : '${(state.adminUsers.where((u) => u.emailVerified).length / state.adminUsers.length * 100).toStringAsFixed(0)}%'),
          const Divider(),
          InfoRow(
              icon: Icons.solar_power_outlined,
              label: 'نسبة الأجهزة المتصلة'.tr,
              value: state.adminDevices.isEmpty
                  ? '—'
                  : '${(state.adminDevices.where((d) => d.connected).length / state.adminDevices.length * 100).toStringAsFixed(0)}%'),
          const Divider(),
          InfoRow(
              icon: Icons.bolt_outlined,
              label: 'القدرة الكلية'.tr,
              value:
                  '${fmt(state.adminDevices.fold(0.0, (a, d) => a + d.totalCapacityKw), 2)} kWp'),
        ]),
      ),
    ]);
  }
}

class _AdminSettings extends StatelessWidget {
  const _AdminSettings({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              _SettingSwitch(
                icon: Icons.build_outlined,
                title: 'وضع الصيانة'.tr,
                subtitle: 'إظهار تنبيه صيانة لمستخدمي المنصة'.tr,
                value: state.adminSettings['maintenanceMode'] == true,
                onChanged: (v) async {
                  final error =
                      await state.adminSaveSettings({'maintenanceMode': v});
                  if (context.mounted) {
                    showAppSnack(context, error ?? 'تم حفظ الإعدادات'.tr,
                        error: error != null);
                  }
                },
              ),
              const Divider(height: 32),
              _SettingSwitch(
                icon: Icons.science_outlined,
                title: 'السماح بوضع Demo'.tr,
                subtitle: 'استكشاف محاكاة موسومة دون حساب'.tr,
                value: state.adminSettings['demoMode'] != false,
                onChanged: (v) async {
                  final error = await state.adminSaveSettings({'demoMode': v});
                  if (context.mounted) {
                    showAppSnack(context, error ?? 'تم حفظ الإعدادات'.tr,
                        error: error != null);
                  }
                },
              ),
            ]),
          ),
          const SizedBox(height: 16),
          InfoBanner(
            title: 'صلاحيات الأدمن'.tr,
            message:
                'تغيير الأدوار والتفعيل والتعطيل يتم عبر Firestore ويخضع لقواعد الأمان email_verified وrole=admin. حذف حسابات Firebase Auth نهائياً يحتاج Admin SDK من الخادم.'.tr,
            icon: Icons.admin_panel_settings_outlined,
            color: AppColors.info,
          ),
        ],
      );
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Row(children: [
        IconBadge(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        Switch(value: value, onChanged: onChanged),
      ]);
}

class _Activity extends StatelessWidget {
  const _Activity({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    if (state.adminActivity.isEmpty) {
      return AppCard(child: Text('لا نشاط مسجل بعد.'.tr));
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(children: [
        for (final e in state.adminActivity) _ActivityRow(entry: e),
      ]),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.entry});
  final ActivityEntry entry;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconBadge(icon: Icons.history_outlined, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(entry.action.tr, style: Theme.of(context).textTheme.titleSmall),
              Text(entry.details.tr, style: Theme.of(context).textTheme.bodySmall),
              Text(
                  '${entry.actorEmail} • ${DateFormat('yyyy-MM-dd HH:mm').format(entry.createdAt)}${entry.simulated ? ' • محاكاة'.tr : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      );
}
