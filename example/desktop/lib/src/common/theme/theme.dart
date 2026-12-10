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

import 'package:fiber_app/theme/desktop.dart';

import 'borders.dart';
import 'colors.dart';
import 'durations.dart';
import 'easings.dart';
import 'fonts.dart';
import 'interaction.dart';
import 'layout.dart';
import 'opacities.dart';
import 'radii.dart';
import 'shadows.dart';
import 'sizes.dart';
import 'spacing.dart';
import 'transitions.dart';

final class Theme extends FiberTheme {
  static const Colors colors = Colors();
  static const Fonts fonts = Fonts();
  static const Interaction interaction = Interaction();
  static const Spacing spacing = Spacing();
  static const Radii radii = Radii();
  static const Borders borders = Borders();
  static const Shadows shadows = Shadows();
  static const Opacities opacities = Opacities();
  static const Sizes sizes = Sizes();
  static const Durations durations = Durations();
  static const Easings easings = Easings();
  static const Layout layout = Layout();
  static const Transitions transitions = Transitions();

  const Theme()
    : super(
        colors: colors,
        fonts: fonts,
        interaction: interaction,
        spacing: spacing,
        radii: radii,
        borders: borders,
        shadows: shadows,
        opacities: opacities,
        sizes: sizes,
        durations: durations,
        easings: easings,
        layout: layout,
        transitions: transitions,
      );
}
