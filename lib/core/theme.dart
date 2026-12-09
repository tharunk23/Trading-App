import 'package:flutter/material.dart';

const Color kGain = Color(0xFF26A69A);
const Color kLoss = Color(0xFFEF5350);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xFF3D5AFE),
    );
