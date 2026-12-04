import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/foundation.dart';

import '../../core/events/data_events.dart';
import '../../core/models/vehicle_model.dart';
import '../../core/models/vehicle_profile.dart';
import '../../core/network/api_exception.dart';
import 'server_vehicle_setup.dart';
import 'vehicle_setup_coordinator.dart';

/// ViewModel da configuração de Veículo, categoria e Ponto de Equilíbrio.
class VehicleSetupViewModel extends ChangeNotifier {
  VehicleSetupViewModel({
    required ServerVehicleSetup server,
    required VehicleSetupCoordinator coordinator,
    DataEvents? events,
  }) : _server = server,
       _coordinator = coordinator,
       _events = events {
    _events?.addListener(_onDataChanged);
    load();
  }

  static const otherModel = 'Outro modelo';

  final ServerVehicleSetup _server;
  final VehicleSetupCoordinator _coordinator;
  final DataEvents? _events;

  VehicleSetupCoordinator get coordinator => _coordinator;

  VehicleModel? _saved;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _modelError;

  /// Bumped on every load so the view rebuilds its text fields.
  int _formVersion = 0;

  VehicleType _type = VehicleType.combustion;
  RideCategory _category = RideCategory.x;
  String _model = '';
  bool _customModel = false;
  String _plate = '';
  VehicleRegime _regime = VehicleRegime.rented;
  double _periodicCost = 680;
  int _currentKm = 0;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isDirty => _isDirty;
  String? get loadError => _loadError;
  String? get modelError => _modelError;
  int get formVersion => _formVersion;

  VehicleType get type => _type;
  RideCategory get category => _category;
  String get model => _model;
  bool get isCustomModel => _customModel;
  String get plate => _plate;
  VehicleRegime get regime => _regime;
  double get periodicCost => _periodicCost;
  int get currentKm => _currentKm;

  List<RideCategory> get availableCategories =>
      VehicleProfile.categoriesFor(_type);

  /// Catalog names plus "Outro modelo" for anything not listed.
  List<String> get modelOptions => [
    ...VehicleProfile.catalogFor(_type).map((m) => m.name),
    otherModel,
  ];

  /// Value shown in the model dropdown.
  String? get selectedModelOption {
    if (_customModel) return otherModel;
    return modelOptions.contains(_model) ? _model : null;
  }

  VehicleProfile get profile => VehicleProfile.of(_type, _category);

  bool get isPremiumModel => VehicleProfile.isPremiumModel(_type, _model);

  /// Weekly vehicle cost divided by the net amount of one ride.
  int get computedBreakEvenRides {
    final weekly = _regime == VehicleRegime.rented
        ? _periodicCost
        : _periodicCost / 4.33;
    final perRide = profile.netPerRide;
    if (perRide <= 0) return 0;
    return (weekly / perRide).ceil();
  }

  /// Day of the week the vehicle cost is covered, at 8 online hours a day.
  String get computedBreakEvenDay {
    final ridesPerDay = profile.ridesPerHour * 8;
    final days = ridesPerDay <= 0 ? 7 : computedBreakEvenRides / ridesPerDay;
    const week = [
      'Segunda-feira',
      'Terça-feira',
      'Quarta-feira',
      'Quinta-feira',
      'Sexta-feira',
      'Sábado',
      'Domingo',
    ];
    return week[days.ceil().clamp(1, 7) - 1];
  }

  Future<void> load() async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      final v = await _server.fetchVehicle();
      _saved = v;
      _type = v.type;
      _category = VehicleProfile.categoriesFor(v.type).contains(v.category)
          ? v.category
          : VehicleProfile.defaultCategoryFor(v.type);
      _model = v.model;
      _customModel = v.model.isNotEmpty && !modelOptions.contains(v.model);
      _plate = v.plate;
      _regime = v.regime;
      _periodicCost = v.periodicCost;
      _currentKm = v.currentOdometerKm;
      _isDirty = false;
      _modelError = null;
      _formVersion++;
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Another scene saved data: refresh, unless the driver is mid-edit.
  void _onDataChanged() {
    if (!_isDirty && !_isSaving) load();
  }

  void _touch() {
    _isDirty = true;
    notifyListeners();
  }

  void setType(VehicleType t) {
    if (t == _type) return;
    _type = t;
    _category = VehicleProfile.defaultCategoryFor(t);
    _model = '';
    _customModel = false;
    _touch();
  }

  void setCategory(RideCategory c) {
    _category = c;
    _touch();
  }

  /// Picks a catalog model, or switches to typing a custom one.
  void selectModelOption(String option) {
    if (option == otherModel) {
      _customModel = true;
      _model = '';
    } else {
      _customModel = false;
      _model = option;
      if (VehicleProfile.isPremiumModel(_type, option)) {
        _category = RideCategory.black;
      }
    }
    _modelError = null;
    _touch();
  }

  void updateCustomModel(String val) {
    _model = val;
    _modelError = null;
    _touch();
  }

  void setRegime(VehicleRegime r) {
    _regime = r;
    _touch();
  }

  void updatePlate(String val) {
    _plate = val.toUpperCase();
    _touch();
  }

  void updatePeriodicCost(double val) {
    _periodicCost = val;
    _touch();
  }

  void updateKm(int val) {
    _currentKm = val;
    _touch();
  }

  /// Saves the vehicle and its operating profile.
  /// Returns the message the view shows (success or error).
  Future<String> save() async {
    if (_model.trim().isEmpty) {
      _modelError = 'Escolha ou digite o modelo do veículo.';
      notifyListeners();
      return 'Falta escolher o modelo do veículo.';
    }
    _isSaving = true;
    notifyListeners();
    try {
      final base = _saved;
      final v = VehicleModel(
        id: base?.id ?? '',
        model: _model.trim(),
        plate: _plate.trim(),
        year: base?.year ?? DateTime.now().year,
        regime: _regime,
        type: _type,
        category: _category,
        currentOdometerKm: _currentKm,
        periodicCost: _periodicCost,
        rentalCompany: base?.rentalCompany,
        breakEvenRides: computedBreakEvenRides,
        breakEvenDay: computedBreakEvenDay,
        depreciationPerKm: base?.depreciationPerKm ?? 0.14,
        cpkEstimated: profile.cpk,
        fuelEfficiencyKmPerLiter: base?.fuelEfficiencyKmPerLiter ?? 11.5,
      );
      await _server.saveVehicle(v);
      await _server.applyOperatingProfile(profile);
      _saved = v;
      _isDirty = false;
      _isSaving = false;
      notifyListeners();
      _events?.changed();
      return 'Veículo salvo! Metas recalculadas para '
          '${_type.label.toLowerCase()}.';
    } on ApiException catch (e) {
      _isSaving = false;
      notifyListeners();
      return 'Não foi possível salvar: ${e.message}';
    }
  }

  @override
  void dispose() {
    _events?.removeListener(_onDataChanged);
    super.dispose();
  }
}
