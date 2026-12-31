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

/// The build_runner builder of opaldb for the projects of the Fiber team,
/// which `build.yaml` names.
///
/// It is the builder of `fiber_opaldb_dart`, whose generated code imports
/// `package:fiber_opaldb/fiber_opaldb.dart` instead, since a project of the
/// team depends on `fiber_opaldb` alone. A package that depends on
/// `fiber_opaldb` gets it without declaring anything; the option `header`
/// is the comment the generated file starts with.
///
/// ```sh
/// dart run build_runner build
/// ```
library;

import 'package:build/build.dart';
import 'package:fiber_opaldb_dart/builder.dart' as sdk;

/// The builder `build.yaml` creates.
Builder opaldb(BuilderOptions options) =>
    sdk.opaldb(options.overrideWith(const BuilderOptions({'library': 'package:fiber_opaldb/fiber_opaldb.dart'})));
