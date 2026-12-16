import 'package:flutter/material.dart';

const Color kNavy = Color(0xFF0B1F3A);
const Color kNavyLight = Color(0xFF14345C);
const Color kGold = Color(0xFFE8B84A);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kNavy,
      colorScheme: const ColorScheme.dark(
        primary: kGold,
        onPrimary: kNavy,
        surface: kNavyLight,
      ),
      cardTheme: const CardThemeData(
        color: kNavyLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
    );
