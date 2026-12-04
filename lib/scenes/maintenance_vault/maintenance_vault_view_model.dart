import 'package:flutter/widgets.dart';

import '../../core/events/data_events.dart';
import '../../core/models/maintenance_model.dart';
import '../../core/network/api_exception.dart';
import 'maintenance_vault_coordinator.dart';
import 'server_maintenance_vault.dart';

/// ViewModel da Carteira de Manutenção e Fundo Preventivo.
class MaintenanceVaultViewModel extends ChangeNotifier {
  MaintenanceVaultViewModel({
    required ServerMaintenanceVault server,
    required MaintenanceVaultCoordinator coordinator,
    DataEvents? events,
  }) : _server = server,
       _coordinator = coordinator,
       _events = events {
    _events?.addListener(_onDataChanged);
    load();
  }

  final ServerMaintenanceVault _server;
  final MaintenanceVaultCoordinator _coordinator;
  final DataEvents? _events;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  MaintenanceModel? _vault;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  MaintenanceModel? get vault => _vault;

  Future<void> load() async {
    _isLoading = _vault == null;
    _error = null;
    notifyListeners();
    try {
      _vault = await _server.fetchVault();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// CPK and reserve change when the vehicle is saved.
  void _onDataChanged() {
    if (!_isSaving) load();
  }

  /// Adds today's reserve to the vault and saves it.
  Future<String> deposit(double amount) async {
    final current = _vault;
    if (current == null)
      return 'Não foi possível salvar: carteira não carregada.';
    _isSaving = true;
    notifyListeners();
    try {
      final balance = current.vaultBalance + amount;
      await _server.updateBalance(balance);
      _vault = current.copyWith(vaultBalance: balance);
      return 'Depósito guardado! Saldo protegido: '
          'R\$ ${balance.toStringAsFixed(2).replaceAll('.', ',')}.';
    } on ApiException catch (e) {
      return 'Não foi possível salvar: ${e.message}';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<String> updateRetention(double percent) async {
    final current = _vault;
    if (current == null) return 'Não foi possível salvar.';
    _vault = current.copyWith(retentionPercent: percent);
    notifyListeners();
    try {
      await _server.updateRetention(percent);
      return 'Reserva ajustada para ${percent.toStringAsFixed(0)}%.';
    } on ApiException catch (e) {
      return 'Não foi possível salvar: ${e.message}';
    }
  }

  void pop(BuildContext context) {
    _coordinator.pop(context);
  }

  @override
  void dispose() {
    _events?.removeListener(_onDataChanged);
    super.dispose();
  }
}
