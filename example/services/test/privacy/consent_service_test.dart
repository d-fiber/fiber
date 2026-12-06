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

import 'package:fiber_services/testing.dart';
import 'package:services/services.dart';

import '../support/services_bed.dart';

void main() {
  test('the analytics are not shared before the user answers', () async {
    // Arrange
    await startServices();

    // Act
    final isShared = Services.privacy.consent.isAnalyticsShared.value;

    // Assert
    expect(isShared, isFalse);
  });

  test('sharing the analytics grants their consent', () async {
    // Arrange
    await startServices();

    // Act
    Services.privacy.consent.setAnalyticsShared(true);

    // Assert
    expect(Services.privacy.consent.isAnalyticsShared.value, isTrue);
    expect(Analytika.consent.state.value, AnalytikaConsent.granted);
    expect(loggedMessages(), contains('Analytics consent changed.'));
  });

  test('no longer sharing the analytics denies their consent', () async {
    // Arrange
    await startServices();
    Services.privacy.consent.setAnalyticsShared(true);

    // Act
    Services.privacy.consent.setAnalyticsShared(false);

    // Assert
    expect(Services.privacy.consent.isAnalyticsShared.value, isFalse);
    expect(Analytika.consent.state.value, AnalytikaConsent.denied);
  });
}
