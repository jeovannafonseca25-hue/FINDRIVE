import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

import '../../core/models/shift_model.dart';
import '../shared/scene_widgets.dart';
import 'shift_log_view_model.dart';

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _date(DateTime d) {
  const days = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  return '${days[d.weekday - 1]}, ${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}';
}

/// "Meus Turnos": weekly summary plus every shift, editable by hand.
class ShiftLogView extends StatelessWidget {
  const ShiftLogView({required this.viewModel, super.key});

  final ShiftLogViewModel viewModel;

  Future<void> _edit(BuildContext context, ShiftModel shift) async {
    final result = await showModalBottomSheet<_EditorResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ShiftEditor(shift: shift, validate: viewModel.validate),
    );
    if (result == null || !context.mounted) return;
    final message = result.delete
        ? await viewModel.delete(result.shift)
        : await viewModel.save(result.shift);
    if (context.mounted) showSaveFeedback(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        Widget body;
        if (viewModel.isLoading) {
          body = const Center(
            child: StateView.loading(message: 'Carregando seus turnos...'),
          );
        } else if (viewModel.error != null) {
          body = Center(
            child: StateView.error(
              message: viewModel.error!,
              onRetry: viewModel.load,
            ),
          );
        } else {
          body = RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: colors.primary, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ÚLTIMOS 7 DIAS',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Gap.sm(),
                      Row(
                        children: [
                          Expanded(
                            child: InfoTile(
                              label: 'Faturado',
                              value: brl(viewModel.weekGross),
                            ),
                          ),
                          Expanded(
                            child: InfoTile(
                              label: 'Lucro líquido',
                              value: brl(viewModel.weekNet),
                            ),
                          ),
                        ],
                      ),
                      const Gap.sm(),
                      Row(
                        children: [
                          Expanded(
                            child: InfoTile(
                              label: 'Horas online',
                              value:
                                  '${viewModel.weekHours.toStringAsFixed(1)} h',
                            ),
                          ),
                          Expanded(
                            child: InfoTile(
                              label: 'Corridas',
                              value: '${viewModel.weekRides}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Gap.md(),
                Card(
                  child: ListTile(
                    key: const Key('shift_open_heatmap'),
                    leading: Icon(
                      Icons.local_fire_department,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Melhores horários para rodar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Mapa de calor por dia da semana'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => viewModel.openSmartShift(context),
                  ),
                ),
                const Gap.md(),
                const SectionHeader(title: 'Seus turnos'),
                if (viewModel.shifts.isEmpty)
                  const StateView.empty(
                    message: 'Nenhum turno ainda. Toque em "Novo turno".',
                  ),
                for (final s in viewModel.shifts)
                  _ShiftCard(shift: s, onTap: () => _edit(context, s)),
              ],
            ),
          );
        }

        return AppScaffold(
          title: 'Meus Turnos',
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('shift_add'),
            onPressed: viewModel.isLoading
                ? null
                : () => _edit(context, viewModel.newDraft()),
            icon: const Icon(Icons.add),
            label: const Text('Novo turno'),
          ),
          body: body,
        );
      },
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.shift, required this.onTap});

  final ShiftModel shift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Older shifts were saved without `endedAt`: derive it from online time.
    final end =
        shift.endedAt ??
        (shift.isOnline
            ? null
            : shift.startedAt.add(
                Duration(
                  seconds:
                      shift.onlineDurationSeconds + shift.breakMinutes * 60,
                ),
              ));
    final lunch = shift.breakMinutes > 0
        ? ' · almoço ${shift.breakStart ?? ''} (${shift.breakMinutes} min)'
        : '';
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        key: ValueKey('shift_${shift.shiftId}'),
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _date(shift.startedAt),
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (shift.isOnline)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        'Em andamento',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const Gap.sm(),
                  Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
              const Gap.xs(),
              Text(
                '${_hm(shift.startedAt)} – ${end == null ? 'agora' : _hm(end)}$lunch',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Gap.sm(),
              Row(
                children: [
                  Expanded(
                    child: InfoTile(
                      label: 'Bruto',
                      value: brl(shift.grossEarned),
                    ),
                  ),
                  Expanded(
                    child: InfoTile(
                      label: 'Líquido/h',
                      value: brl(shift.netHourlyRate),
                    ),
                  ),
                  Expanded(
                    child: InfoTile(
                      label: 'Corridas',
                      value: '${shift.ridesCompleted} · ${shift.kmDriven} km',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorResult {
  const _EditorResult(this.shift, {this.delete = false});
  final ShiftModel shift;
  final bool delete;
}

/// Form for one shift. Its fields are UI state; the result goes to the VM.
class _ShiftEditor extends StatefulWidget {
  const _ShiftEditor({required this.shift, required this.validate});
  final ShiftModel shift;

  /// The ViewModel's rules; the sheet stays open while this returns an error.
  final String? Function(ShiftModel) validate;

  @override
  State<_ShiftEditor> createState() => _ShiftEditorState();
}

class _ShiftEditorState extends State<_ShiftEditor> {
  String? _error;

  late DateTime _start = widget.shift.startedAt;
  late DateTime? _end =
      widget.shift.endedAt ??
      (widget.shift.isOnline || widget.shift.shiftId.isEmpty
          ? null
          : widget.shift.startedAt.add(
              Duration(
                seconds:
                    widget.shift.onlineDurationSeconds +
                    widget.shift.breakMinutes * 60,
              ),
            ));
  late bool _hasLunch = widget.shift.breakMinutes > 0;
  late TimeOfDay _lunchStart =
      _parse(widget.shift.breakStart) ?? const TimeOfDay(hour: 12, minute: 0);
  late int _lunchMinutes = widget.shift.breakMinutes > 0
      ? widget.shift.breakMinutes
      : 60;

  late final _gross = TextEditingController(
    text: _money(widget.shift.grossEarned),
  );
  late final _rides = TextEditingController(
    text: '${widget.shift.ridesCompleted}',
  );
  late final _km = TextEditingController(text: '${widget.shift.kmDriven}');
  late final _fuel = TextEditingController(
    text: _money(widget.shift.fuelSpent),
  );

  static String _money(double v) =>
      v == 0 ? '' : v.toStringAsFixed(2).replaceAll('.', ',');

  static double _num(String s) =>
      double.tryParse(s.replaceAll('.', '').replaceAll(',', '.')) ?? 0;

  static TimeOfDay? _parse(String? hm) {
    if (hm == null) return null;
    final p = hm.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
  }

  static String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _gross.dispose();
    _rides.dispose();
    _km.dispose();
    _fuel.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null) return;
    setState(() {
      final diff = DateTime(
        d.year,
        d.month,
        d.day,
      ).difference(DateTime(_start.year, _start.month, _start.day));
      _start = _start.add(diff);
      if (_end != null) _end = _end!.add(diff);
    });
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) => showTimePicker(
    context: context,
    initialTime: initial,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );

  DateTime _onDay(TimeOfDay t, {required DateTime after}) {
    var d = DateTime(_start.year, _start.month, _start.day, t.hour, t.minute);
    if (!d.isAfter(after)) d = d.add(const Duration(days: 1)); // past midnight
    return d;
  }

  ShiftModel get _result => widget.shift.copyWith(
    startedAt: _start,
    endedAt: _end,
    clearEndedAt: _end == null,
    breakStart: _hasLunch ? _fmt(_lunchStart) : null,
    breakMinutes: _hasLunch ? _lunchMinutes : 0,
    clearBreak: !_hasLunch,
    grossEarned: _num(_gross.text),
    ridesCompleted: _num(_rides.text).round(),
    kmDriven: _num(_km.text).round(),
    fuelSpent: _num(_fuel.text),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isNew = widget.shift.shiftId.isEmpty;

    Widget timeButton(
      String label,
      String value,
      VoidCallback onTap,
      Key key,
    ) => Expanded(
      child: OutlinedButton(
        key: key,
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isNew ? 'Novo turno' : 'Editar turno',
              style: AppTypography.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap.md(),
            Row(
              children: [
                timeButton(
                  'Dia',
                  _date(_start),
                  _pickDate,
                  const Key('shift_day'),
                ),
                const Gap.sm(),
                timeButton('Início', _hm(_start), () async {
                  final t = await _pickTime(TimeOfDay.fromDateTime(_start));
                  if (t == null) return;
                  setState(() {
                    _start = DateTime(
                      _start.year,
                      _start.month,
                      _start.day,
                      t.hour,
                      t.minute,
                    );
                  });
                }, const Key('shift_start')),
                const Gap.sm(),
                timeButton(
                  'Fim',
                  _end == null ? 'agora' : _hm(_end!),
                  () async {
                    final t = await _pickTime(
                      TimeOfDay.fromDateTime(_end ?? DateTime.now()),
                    );
                    if (t == null) return;
                    setState(() => _end = _onDay(t, after: _start));
                  },
                  const Key('shift_end'),
                ),
              ],
            ),
            SwitchListTile(
              key: const Key('shift_running'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Turno ainda em andamento'),
              value: _end == null,
              onChanged: (running) => setState(() {
                _end = running ? null : DateTime.now();
              }),
            ),
            const Divider(),
            SwitchListTile(
              key: const Key('shift_lunch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Parei para almoçar'),
              subtitle: const Text('A pausa não conta como hora online'),
              value: _hasLunch,
              onChanged: (v) => setState(() => _hasLunch = v),
            ),
            if (_hasLunch) ...[
              Row(
                children: [
                  timeButton('Almoço às', _fmt(_lunchStart), () async {
                    final t = await _pickTime(_lunchStart);
                    if (t != null) setState(() => _lunchStart = t);
                  }, const Key('shift_lunch_start')),
                ],
              ),
              const Gap.sm(),
              ChoicePills<int>(
                options: const [30, 45, 60, 90, 120],
                selected: _lunchMinutes,
                labelOf: (m) => m < 60
                    ? '$m min'
                    : m % 60 == 0
                    ? '${m ~/ 60}h'
                    : '${m ~/ 60}h${m % 60}',
                onSelected: (m) => setState(() => _lunchMinutes = m),
              ),
            ],
            const Divider(),
            const Gap.sm(),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('shift_gross'),
                    label: 'Faturado (R\$)',
                    controller: _gross,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                const Gap.sm(),
                Expanded(
                  child: AppTextField(
                    key: const Key('shift_rides'),
                    label: 'Corridas',
                    controller: _rides,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const Gap.md(),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('shift_km'),
                    label: 'Km rodados',
                    controller: _km,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const Gap.sm(),
                Expanded(
                  child: AppTextField(
                    key: const Key('shift_fuel'),
                    label: 'Combustível/recarga (R\$)',
                    controller: _fuel,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
              ],
            ),
            const Gap.lg(),
            if (_error != null) ...[
              InlineError(message: _error!),
              const Gap.sm(),
            ],
            AppButton(
              key: const Key('shift_submit'),
              label: isNew ? 'Adicionar turno' : 'Salvar turno',
              onPressed: () {
                final draft = _result;
                final problem = widget.validate(draft);
                if (problem != null) {
                  setState(() => _error = problem);
                  return;
                }
                Navigator.of(context).pop(_EditorResult(draft));
              },
            ),
            if (!isNew) ...[
              const Gap.sm(),
              AppButton.text(
                label: 'Excluir turno',
                onPressed: () =>
                    Navigator.of(context)
                        .pop(_EditorResult(widget.shift, delete: true)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
