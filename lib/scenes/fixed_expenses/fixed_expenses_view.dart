import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';

import '../../core/models/fixed_expense.dart';
import '../shared/scene_widgets.dart';
import 'fixed_expenses_view_model.dart';

/// Fixed monthly bills and debts, grouped into home and vehicle.
class FixedExpensesView extends StatelessWidget {
  const FixedExpensesView({required this.viewModel, super.key});

  final FixedExpensesViewModel viewModel;

  Future<void> _edit(BuildContext context, [FixedExpense? expense]) async {
    final result = await showModalBottomSheet<_EditorResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _ExpenseEditor(expense: expense, validate: viewModel.validate),
    );
    if (result == null || !context.mounted) return;
    final message = result.delete
        ? await viewModel.delete(result.expense)
        : await viewModel.save(result.expense);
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
            child: StateView.loading(message: 'Carregando despesas...'),
          );
        } else if (viewModel.error != null) {
          body = Center(
            child: StateView.error(
              message: viewModel.error!,
              onRetry: viewModel.load,
            ),
          );
        } else {
          body = ListView(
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
                      'TOTAL DE CONTAS FIXAS POR MÊS',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Gap.xs(),
                    Text(
                      brl(viewModel.total),
                      style: AppTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                      ),
                    ),
                    const Gap.md(),
                    Row(
                      children: [
                        Expanded(
                          child: InfoTile(
                            label: 'Casa',
                            value: brl(viewModel.totalOf(ExpenseCategory.home)),
                          ),
                        ),
                        Expanded(
                          child: InfoTile(
                            label: 'Veículo',
                            value: brl(
                              viewModel.totalOf(ExpenseCategory.vehicle),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap.sm(),
                    Text(
                      'Esses valores entram direto na sua meta diária.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              for (final category in ExpenseCategory.values) ...[
                const Gap.lg(),
                SectionHeader(
                  title: 'Contas da ${category.label.toLowerCase()}',
                ),
                if (viewModel.itemsOf(category).isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      'Nenhuma conta cadastrada.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final e in viewModel.itemsOf(category))
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ListTile(
                      key: ValueKey('expense_${e.id}'),
                      onTap: () => _edit(context, e),
                      leading: Icon(
                        category == ExpenseCategory.home
                            ? Icons.home_outlined
                            : Icons.directions_car_outlined,
                        color: colors.primary,
                      ),
                      title: Text(
                        e.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('Vence todo dia ${e.dueDay}'),
                      trailing: Text(
                        brl(e.amount),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ],
          );
        }

        return AppScaffold(
          title: 'Despesas fixas',
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('expense_add'),
            onPressed: viewModel.isLoading ? null : () => _edit(context),
            icon: const Icon(Icons.add),
            label: const Text('Nova despesa'),
          ),
          body: body,
        );
      },
    );
  }
}

class _EditorResult {
  const _EditorResult(this.expense, {this.delete = false});
  final FixedExpense expense;
  final bool delete;
}

/// Bottom sheet form; its text state is UI-only and handed back on submit.
class _ExpenseEditor extends StatefulWidget {
  const _ExpenseEditor({required this.validate, this.expense});
  final FixedExpense? expense;

  /// The ViewModel's rules; the sheet stays open while this returns an error.
  final String? Function(FixedExpense) validate;

  @override
  State<_ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<_ExpenseEditor> {
  String? _error;

  late final _name = TextEditingController(text: widget.expense?.name ?? '');
  late final _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : widget.expense!.amount.toStringAsFixed(2).replaceAll('.', ','),
  );
  late final _day = TextEditingController(
    text: widget.expense?.dueDay.toString() ?? '10',
  );
  late ExpenseCategory _category =
      widget.expense?.category ?? ExpenseCategory.home;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _day.dispose();
    super.dispose();
  }

  FixedExpense get _value => FixedExpense(
    id: widget.expense?.id ?? '',
    name: _name.text,
    amount:
        double.tryParse(
          _amount.text.replaceAll('.', '').replaceAll(',', '.'),
        ) ??
        0,
    dueDay: int.tryParse(_day.text) ?? 0,
    category: _category,
  );

  @override
  Widget build(BuildContext context) {
    final isNew = widget.expense == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isNew ? 'Nova despesa fixa' : 'Editar despesa',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap.md(),
          ChoicePills<ExpenseCategory>(
            options: ExpenseCategory.values,
            selected: _category,
            labelOf: (c) => c.label,
            onSelected: (c) => setState(() => _category = c),
          ),
          const Gap.md(),
          AppTextField(
            key: const Key('expense_name'),
            label: 'Nome (ex: Aluguel, Luz, Parcela do carro)',
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            prefixIcon: Icons.receipt_long_outlined,
          ),
          const Gap.md(),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AppTextField(
                  key: const Key('expense_amount'),
                  label: 'Valor por mês (R\$)',
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  prefixIcon: Icons.payments_outlined,
                ),
              ),
              const Gap.sm(),
              Expanded(
                flex: 2,
                child: AppTextField(
                  key: const Key('expense_day'),
                  label: 'Vence dia',
                  controller: _day,
                  keyboardType: TextInputType.number,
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
            key: const Key('expense_submit'),
            label: isNew ? 'Adicionar despesa' : 'Salvar alterações',
            onPressed: () {
              final value = _value;
              final problem = widget.validate(value);
              if (problem != null) {
                setState(() => _error = problem);
                return;
              }
              Navigator.of(context).pop(_EditorResult(value));
            },
          ),
          if (!isNew) ...[
            const Gap.sm(),
            AppButton.text(
              label: 'Excluir despesa',
              onPressed: () =>
                  Navigator.of(context)
                      .pop(_EditorResult(widget.expense!, delete: true)),
            ),
          ],
        ],
      ),
    );
  }
}
