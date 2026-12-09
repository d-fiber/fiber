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
import 'package:fiber_app/theme/mobile.dart';

final class AppColors extends ThemeColors {
  const AppColors();

  @override
  AppActionColors get action => const AppActionColors();

  @override
  AppBackgroundColors get background => const AppBackgroundColors();

  @override
  AppTextColors get text => const AppTextColors();

  @override
  AppFeedbackColors get feedback => const AppFeedbackColors();

  @override
  AppOutlineColors get outline => const AppOutlineColors();

  Color get accent => const ThemeColor(light: Color(0xFF7C3AED), dark: Color(0xFFA78BFA)).color;
}

final class AppActionColors extends ActionColors {
  const AppActionColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFF4F46E5), dark: Color(0xFF818CF8)).color;

  @override
  Color get link => const ThemeColor(light: Color(0xFF2563EB), dark: Color(0xFF60A5FA)).color;
}

final class AppBackgroundColors extends BackgroundColors {
  const AppBackgroundColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFFF8FAFC), dark: Color(0xFF0B1120)).color;

  @override
  Color get secondary => const ThemeColor(light: Color(0xFFFFFFFF), dark: Color(0xFF111827)).color;
}

final class AppTextColors extends TextColors {
  const AppTextColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFF0F172A), dark: Color(0xFFF1F5F9)).color;

  @override
  Color get secondary => const ThemeColor(light: Color(0xFF475569), dark: Color(0xFF94A3B8)).color;
}

final class AppFeedbackColors extends FeedbackColors {
  const AppFeedbackColors();

  @override
  Color get error => const ThemeColor(light: Color(0xFFDC2626), dark: Color(0xFFF87171)).color;

  @override
  Color get success => const ThemeColor(light: Color(0xFF16A34A), dark: Color(0xFF4ADE80)).color;
}

final class AppOutlineColors extends OutlineColors {
  const AppOutlineColors();

  @override
  Color get border => const ThemeColor(light: Color(0xFFE2E8F0), dark: Color(0xFF334155)).color;
}
