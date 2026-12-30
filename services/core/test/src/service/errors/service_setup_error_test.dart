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

import 'package:fiber_core_services/fiber_core_services.dart';
import 'package:test/test.dart';

abstract interface class _InvoiceService {}

void main() {
  test('a cycle names the type that needs itself', () {
    // Arrange
    final error = ServiceCycleError(_InvoiceService);

    // Act
    final text = error.toString();

    // Assert
    expect(error.type, _InvoiceService);
    expect(text, startsWith('ServiceCycleError: _InvoiceService needs itself'));
  });

  test('a second service tells to dispose of the services first', () {
    // Arrange
    final error = ServiceAlreadyRegisteredError(_InvoiceService);

    // Act
    final text = error.toString();

    // Assert
    expect(error.name, 'ServiceAlreadyRegisteredError');
    expect(text, contains('call Services.dispose() before setting another one'));
  });

  test('a type no service is read as tells which type to name', () {
    // Arrange
    final error = ServiceNotRegistrableError(String);

    // Act
    final text = error.toString();

    // Assert
    expect(error, isA<ServiceSetupError>());
    expect(text, contains('No service is read as String'));
  });
}
