import 'package:flutter/material.dart';

import '../model/carbonfootprint_model.dart';

//import '../../model/carbonfootprint_model.dart';

class CarbonCalculatorController extends ChangeNotifier {
  final CarbonFootprintModel _model = CarbonFootprintModel();

  CarbonFootprintModel get model => _model;

  void updateTransportMode(String mode) {
    _model.transportMode = mode;
    notifyListeners();
  }

  void updateDailyDistance(double distance) {
    _model.dailyDistanceKm = distance;
    notifyListeners();
  }

  void updateElectricity(double kwh) {
    _model.monthlyElectricityKwh = kwh;
    notifyListeners();
  }

  void updateCookingFuel(String fuel) {
    _model.cookingFuel = fuel;
    notifyListeners();
  }

  void updateDietPreference(String diet) {
    _model.dietPreference = diet;
    notifyListeners();
  }

  void updateShopping(double amount) {
    _model.monthlyShopping = amount;
    notifyListeners();
  }

  void updateWaste(double kg) {
    _model.monthlyWasteKg = kg;
    notifyListeners();
  }

  void resetCalculator() {
    _model.reset();
    _isCalculated = false;
    notifyListeners();
  }

  // Calculation state
  bool _isCalculated = false;
  bool get isCalculated => _isCalculated;

  // Calculate and store results
  double? _calculatedFootprint;
  String? _calculatedLevel;
  String? _calculatedMessage;
  Color? _calculatedColor;
  List<Color>? _calculatedGradient;
  Map<String, double>? _calculatedBreakdown;

  void calculateFootprint() {
    _calculatedFootprint = _model.totalCarbonFootprint;
    _calculatedLevel = _model.footprintLevel;
    _calculatedMessage = _model.footprintMessage;
    _calculatedColor = _model.footprintColor;
    _calculatedGradient = _model.footprintGradient;
    _calculatedBreakdown = Map.from(_model.emissionBreakdown);
    _isCalculated = true;
    notifyListeners();
  }

  double get totalFootprint => _calculatedFootprint ?? 0;
  String get level => _calculatedLevel ?? 'Not Calculated';
  String get message => _calculatedMessage ?? 'Click Calculate to see results';
  Color get color => _calculatedColor ?? Colors.grey;
  List<Color> get gradient => _calculatedGradient ?? [Colors.grey, Colors.grey];
  Map<String, double> get breakdown => _calculatedBreakdown ?? {};
}
