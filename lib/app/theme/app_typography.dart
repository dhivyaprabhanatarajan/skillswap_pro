import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography{
  static TextStyle heading = GoogleFonts.playfairDisplay(
    fontSize: 28,
    fontWeight: FontWeight.bold,
  );

  static TextStyle title = GoogleFonts.playfairDisplay(
    fontSize: 20,
    fontWeight: FontWeight.w600
  );

  static TextStyle subtitle = GoogleFonts.ebGaramond(
    fontSize: 18,
    fontWeight: FontWeight.w500
  );

  static TextStyle body = GoogleFonts.ebGaramond(
    fontSize: 16,
    fontWeight: FontWeight.normal
  );

  static TextStyle caption = GoogleFonts.ebGaramond(
    fontSize: 14,
    fontWeight: FontWeight.normal
  );
}

