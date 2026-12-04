import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

import '../../core/models/vehicle_profile.dart';
import '../shared/scene_widgets.dart';
import 'vehicle_setup_view_model.dart';

class VehicleSetupView extends StatelessWidget {
  const VehicleSetupView({required this.viewModel, super.key});

  final VehicleSetupViewModel viewModel;

  static IconData _typeIcon(VehicleType t) => switch (t) {
    VehicleType.combustion => Icons.local_gas_station_outlined,
    VehicleType.electric => Icons.electric_bolt_outlined,
    VehicleType.motorcycle => Icons.two_wheeler_outlined,
  };

  Future<void> _save(BuildContext context) async {
    final message = await viewModel.save();
    if (context.mounted) showSaveFeedback(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.isLoading) {
          return const AppScaffold(
            title: 'Meu Veículo',
            body: Center(
              child: StateView.loading(message: 'Carregando veículo...'),
            ),
          );
        }
        if (viewModel.loadError != null) {
          return AppScaffold(
            title: 'Meu Veículo',
            body: Center(
              child: StateView.error(
                message: viewModel.loadError!,
                onRetry: viewModel.load,
              ),
            ),
          );
        }

        final isRented = viewModel.regime == VehicleRegime.rented;
        final profile = viewModel.profile;
        final v = viewModel.formVersion;

        return AppScaffold(
          title: 'Meu Veículo',
          body: ListView(
            children: [
              if (viewModel.isDirty)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_note,
                        color: colors.onPrimaryContainer,
                        size: 20,
                      ),
                      const Gap.sm(),
                      Expanded(
                        child: Text(
                          'Alterações não salvas. Toque em "Salvar veículo".',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SectionHeader(title: 'Tipo de veículo'),
              ChoicePills<VehicleType>(
                options: VehicleType.values,
                selected: viewModel.type,
                labelOf: (t) => t.label,
                iconOf: _typeIcon,
                onSelected: viewModel.setType,
              ),
              const Gap.lg(),

              const SectionHeader(title: 'Categoria em que você roda'),
              ChoicePills<RideCategory>(
                options: viewModel.availableCategories,
                selected: viewModel.category,
                labelOf: (c) => c.label,
                onSelected: viewModel.setCategory,
              ),
              const Gap.lg(),

              const SectionHeader(title: 'Modelo'),
              DropdownButtonFormField<String>(
                key: ValueKey('model_${viewModel.type}_$v'),
                initialValue: viewModel.selectedModelOption,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Modelo do veículo',
                  prefixIcon: Icon(_typeIcon(viewModel.type)),
                  errorText: viewModel.isCustomModel
                      ? null
                      : viewModel.modelError,
                ),
                items: [
                  for (final option in viewModel.modelOptions)
                    DropdownMenuItem(
                      value: option,
                      child: Text(
                        VehicleProfile.isPremiumModel(viewModel.type, option)
                            ? '$option  ·  Premium'
                            : option,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) viewModel.selectModelOption(value);
                },
              ),
              if (viewModel.isCustomModel) ...[
                const Gap.md(),
                AppTextField(
                  key: ValueKey('custom_model_$v'),
                  label: 'Digite o modelo',
                  hint: 'ex: Nissan Kicks 1.6',
                  initialValue: viewModel.model,
                  prefixIcon: Icons.edit_outlined,
                  errorText: viewModel.modelError,
                  onChanged: viewModel.updateCustomModel,
                ),
              ],
              const Gap.md(),
              AppTextField(
                key: ValueKey('plate_$v'),
                label: 'Placa',
                hint: 'ex: BRA2E19',
                initialValue: viewModel.plate,
                textCapitalization: TextCapitalization.characters,
                prefixIcon: Icons.badge_outlined,
                onChanged: viewModel.updatePlate,
              ),
              const Gap.lg(),

              const SectionHeader(title: 'Alugado ou próprio?'),
              ChoicePills<VehicleRegime>(
                options: VehicleRegime.values,
                selected: viewModel.regime,
                labelOf: (r) =>
                    r == VehicleRegime.rented ? 'Alugado' : 'Próprio',
                onSelected: viewModel.setRegime,
              ),
              const Gap.md(),
              AppTextField(
                key: ValueKey('cost_${viewModel.regime}_$v'),
                label: isRented
                    ? 'Aluguel semanal (R\$)'
                    : 'Custo mensal (parcela + IPVA + seguro)',
                hint: isRented ? 'ex: 680' : 'ex: 1180',
                initialValue: viewModel.periodicCost.toStringAsFixed(0),
                keyboardType: TextInputType.number,
                prefixIcon: Icons.payments_outlined,
                onChanged: (val) {
                  final parsed = double.tryParse(val.replaceAll(',', '.'));
                  if (parsed != null && parsed >= 0) {
                    viewModel.updatePeriodicCost(parsed);
                  }
                },
              ),
              const Gap.md(),
              AppTextField(
                key: ValueKey('km_$v'),
                label: 'Quilometragem atual (hodômetro)',
                hint: 'ex: 48430',
                initialValue: viewModel.currentKm.toString(),
                keyboardType: TextInputType.number,
                prefixIcon: Icons.speed_outlined,
                onChanged: (val) {
                  final parsed = int.tryParse(val);
                  if (parsed != null && parsed >= 0) viewModel.updateKm(parsed);
                },
              ),
              const Gap.lg(),

              const SectionHeader(title: 'Como isso muda suas contas'),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: colors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InfoTile(
                            label: 'Ticket médio',
                            value: brl(profile.averageTicket),
                          ),
                        ),
                        Expanded(
                          child: InfoTile(
                            label: 'Corridas por hora',
                            value: profile.ridesPerHour.toStringAsFixed(1),
                          ),
                        ),
                      ],
                    ),
                    const Gap.md(),
                    Row(
                      children: [
                        Expanded(
                          child: InfoTile(
                            label: viewModel.type == VehicleType.electric
                                ? 'Energia (recarga)'
                                : 'Combustível',
                            value:
                                '${(profile.energyExpenseRate * 100).toStringAsFixed(0)}% do bruto',
                          ),
                        ),
                        Expanded(
                          child: InfoTile(
                            label: 'Desgaste (CPK)',
                            value: '${brl(profile.cpk)}/km',
                          ),
                        ),
                      ],
                    ),
                    const Gap.md(),
                    InfoTile(
                      label: 'Reserva de manutenção',
                      value:
                          '${(profile.maintenanceRetentionRate * 100).toStringAsFixed(0)}% de cada corrida',
                    ),
                    const Gap.sm(),
                    Text(
                      'Ao salvar, a meta diária, o valor por corrida e a reserva '
                      'são recalculados com esses números.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap.lg(),

              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: colors.primary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PONTO DE EQUILÍBRIO DA SEMANA',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Gap.xs(),
                    Text(
                      '${viewModel.computedBreakEvenRides} corridas',
                      style: AppTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Gap.xs(),
                    Text(
                      'Rodando ~8h por dia, a partir de '
                      '${viewModel.computedBreakEvenDay.toLowerCase()} cada '
                      'corrida já é lucro.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap.xl(),

              AppButton(
                key: const Key('vehicle_save'),
                label: 'Salvar veículo',
                isLoading: viewModel.isSaving,
                onPressed: () => _save(context),
              ),
              const Gap.xl(),
            ],
          ),
        );
      },
    );
  }
}
