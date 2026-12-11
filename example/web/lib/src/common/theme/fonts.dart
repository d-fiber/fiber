// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_app/fiber_app.dart';
import 'package:fiber_app/theme/web.dart';

final class Fonts extends FiberFonts {
  const Fonts();

  @override
  ThemeFontFamily get family => FontFamily.inter;

  TextStyle get display =>
      const ThemeFont.all(Font(size: 56, weight: FontWeight.w700, height: 64 / 56, letterSpacing: 0)).style;

  TextStyle get largeTitle =>
      const ThemeFont.all(Font(size: 40, weight: FontWeight.w600, height: 52 / 40, letterSpacing: 0)).style;

  TextStyle get title1 =>
      const ThemeFont.all(Font(size: 32, weight: FontWeight.w600, height: 40 / 32, letterSpacing: 0)).style;

  TextStyle get title2 =>
      const ThemeFont.all(Font(size: 28, weight: FontWeight.w600, height: 36 / 28, letterSpacing: 0)).style;

  TextStyle get title3 =>
      const ThemeFont.all(Font(size: 24, weight: FontWeight.w600, height: 32 / 24, letterSpacing: 0)).style;

  TextStyle get subtitle1 =>
      const ThemeFont.all(Font(size: 20, weight: FontWeight.w600, height: 26 / 20, letterSpacing: 0)).style;

  TextStyle get subtitle2 =>
      const ThemeFont.all(Font(size: 16, weight: FontWeight.w600, height: 22 / 16, letterSpacing: 0)).style;

  TextStyle get subtitle2Stronger =>
      const ThemeFont.all(Font(size: 16, weight: FontWeight.w700, height: 22 / 16, letterSpacing: 0)).style;

  TextStyle get body1 =>
      const ThemeFont.all(Font(size: 16, weight: FontWeight.w400, height: 24 / 16, letterSpacing: 0)).style;

  TextStyle get body1Strong =>
      const ThemeFont.all(Font(size: 14, weight: FontWeight.w600, height: 20 / 14, letterSpacing: 0)).style;

  TextStyle get body1Stronger =>
      const ThemeFont.all(Font(size: 14, weight: FontWeight.w700, height: 20 / 14, letterSpacing: 0)).style;

  TextStyle get caption1 =>
      const ThemeFont.all(Font(size: 12, weight: FontWeight.w400, height: 16 / 12, letterSpacing: 0)).style;

  TextStyle get caption1Strong =>
      const ThemeFont.all(Font(size: 12, weight: FontWeight.w600, height: 16 / 12, letterSpacing: 0)).style;

  TextStyle get caption1Stronger =>
      const ThemeFont.all(Font(size: 12, weight: FontWeight.w700, height: 16 / 12, letterSpacing: 0)).style;

  TextStyle get caption2 =>
      const ThemeFont.all(Font(size: 10, weight: FontWeight.w400, height: 14 / 10, letterSpacing: 0)).style;

  TextStyle get caption2Strong =>
      const ThemeFont.all(Font(size: 10, weight: FontWeight.w600, height: 14 / 10, letterSpacing: 0)).style;
}
