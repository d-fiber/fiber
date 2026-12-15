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

/// The diagnostic codes the analysis of the example of a package must
/// report, by package name.
///
/// An example listed here shows diagnostics on purpose: its analysis may
/// report warnings and infos but no error, and every code of its list must
/// appear, which proves the analyzer plugin ran. Every other example must
/// report nothing.
///
/// ```dart
/// expectedExampleDiagnostics['fiber_app_lints']; // ['prefer_provider_select', ...]
/// ```
const Map<String, List<String>> expectedExampleDiagnostics = <String, List<String>>{
  'fiber_app_lints': <String>[
    'prefer_provider_select',
    'select_builder_mismatch',
    'select_mutable_object',
    'stale_provider_read',
    'unguarded_notify',
    'unremoved_listener',
    'unstored_subscription',
    'untyped_provider_builder',
  ],
};
