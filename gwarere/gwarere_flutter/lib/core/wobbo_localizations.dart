// Wobbo is built on Flutter's original Material library, whose
// MaterialLocalizations differ from material_ui's, so its default delegate
// comes from there on purpose.
// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as legacy
    show DefaultMaterialLocalizations;
import 'package:material_ui/material_ui.dart' show LocalizationsDelegate;

/// Wobbo's dialogs and tours come from Flutter's original Material library,
/// while Gwaréré uses the newer `material_ui` package. Both define their own
/// `MaterialLocalizations`, so the app hands wobbo the original defaults too.
///
/// Pass these to [MaterialApp.localizationsDelegates] in the app and in tests.
const List<LocalizationsDelegate<dynamic>> wobboLocalizationsDelegates = [
  legacy.DefaultMaterialLocalizations.delegate,
];
