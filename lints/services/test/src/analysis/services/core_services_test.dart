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

import 'package:fiber_services_lints/src/rules/naming/service_impl_name.dart';
import 'package:fiber_services_lints/src/rules/permissions/permission_request_in_initialize.dart';
import 'package:fiber_services_lints/src/rules/shape/service_contract_types.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/services_rule_test_base.dart';

void main() => defineReflectiveSuite(() {
  defineReflectiveTests(CoreServicesReadTest);
  defineReflectiveTests(CoreServicesBackendTest);
  defineReflectiveTests(CoreServicesToolsTest);
});

/// `@Service` and `ServiceImpl` as `fiber_core_services` declares them.
const String _core =
    'final class Service {\n'
    '  final bool isInternal;\n\n'
    '  const Service({this.isInternal = false});\n'
    '}\n\n'
    'abstract base class ServiceImpl {\n'
    '  const ServiceImpl();\n\n'
    '  Future<void> initialize() async {}\n\n'
    '  void dispose() {}\n'
    '}\n';

/// `fiber_app_services`, which exports the core and gives the services
/// their tools through `ServiceToolsExtension`.
const String _app =
    "export 'package:fiber_core_services/fiber_core_services.dart';\n\n"
    "import 'package:fiber_core_services/fiber_core_services.dart';\n\n"
    'enum PermissionStatus { granted, denied }\n\n'
    'final class PermissionPart {\n'
    '  const PermissionPart();\n\n'
    '  Future<PermissionStatus> request() async => PermissionStatus.granted;\n'
    '}\n\n'
    'final class Permissions {\n'
    '  static const Permissions instance = Permissions._();\n\n'
    '  const Permissions._();\n\n'
    '  PermissionPart get camera => const PermissionPart();\n'
    '}\n\n'
    'extension ServiceToolsExtension on ServiceImpl {\n'
    '  Permissions get permissions => Permissions.instance;\n'
    '}\n';

/// `fiber_backend_services`, which exports the core.
const String _backend = "export 'package:fiber_core_services/fiber_core_services.dart';\n";

const String _appImport = "import 'package:fiber_app_services/fiber_app_services.dart';\n\n";

const String _backendImport = "import 'package:fiber_backend_services/fiber_backend_services.dart';\n\n";

/// Declares the three packages of the services.
void _declarePackages(ServicesRuleTest test) {
  test.newPackage('fiber_core_services').addFile('lib/fiber_core_services.dart', _core);
  test.newPackage('fiber_app_services').addFile('lib/fiber_app_services.dart', _app);
  test.newPackage('fiber_backend_services').addFile('lib/fiber_backend_services.dart', _backend);
}

/// The rules read a service whose `@Service` and `ServiceImpl` come from
/// `fiber_core_services`, through the app or the backend.
@reflectiveTest
final class CoreServicesReadTest extends ServicesRuleTest {
  static const String _file = 'src/clock/clock_service.dart';
  static const String _service =
      'abstract interface class ClockService {}\n\n'
      '@Service(isInternal: true)\n'
      'final class SystemClockService extends ServiceImpl implements ClockService {}\n';

  @override
  void setUp() {
    rule = ServiceImplName();
    _declarePackages(this);
    super.setUp();
  }

  Future<void> test_appServiceRead() async {
    // Arrange
    const code = '$_appImport$_service';

    // Assert
    await assertInFile(file: _file, code: code, at: <String>['SystemClockService']);
  }

  Future<void> test_backendServiceRead() async {
    // Arrange
    const code = '$_backendImport$_service';

    // Assert
    await assertInFile(file: _file, code: code, at: <String>['SystemClockService']);
  }
}

/// A service is one of the server when its library imports
/// `fiber_backend_services`, though its `ServiceImpl` comes from the core.
@reflectiveTest
final class CoreServicesBackendTest extends ServicesRuleTest {
  static const String _file = 'src/todos/todo_service.dart';

  static String _fileOf(String import) =>
      '$import'
      "import 'package:test/gen/capabilities/database.dart';\n\n"
      'abstract interface class TodoService {\n'
      '  Future<Todo> add(TodoId id);\n'
      '}\n\n'
      '@Service()\n'
      'abstract base class TodoServiceImpl extends ServiceImpl implements TodoService {}\n';

  @override
  void setUp() {
    rule = ServiceContractTypes();
    _declarePackages(this);
    super.setUp();
    write(
      file: 'gen/capabilities/database.dart',
      code: 'final class Todo {}\n\nextension type const TodoId(String value) {}\n',
    );
  }

  Future<void> test_appServiceRefusesARowOfGen() async {
    // Arrange
    final code = _fileOf(_appImport);

    // Assert
    await assertInFile(file: _file, code: code, at: <String>['^Todo^>', '^TodoId^ id']);
  }

  Future<void> test_backendServiceExposesTheTypesOfGen() async {
    // Arrange
    final code = _fileOf(_backendImport);

    // Assert
    await assertInFile(file: _file, code: code);
  }
}

/// The `permissions` of `ServiceToolsExtension`, the extension of the app, reads as
/// the getter of `ServiceImpl` did.
@reflectiveTest
final class CoreServicesToolsTest extends ServicesRuleTest {
  static const String _file = 'src/scan/scan_service.dart';

  @override
  void setUp() {
    rule = PermissionRequestInInitialize();
    _declarePackages(this);
    super.setUp();
  }

  Future<void> test_askedInInitializeThroughTheExtension() async {
    // Arrange
    const code =
        '$_appImport'
        'abstract interface class ScanService {}\n\n'
        '@Service()\n'
        'final class ScanServiceImpl extends ServiceImpl implements ScanService {\n'
        '  @override\n'
        '  Future<void> initialize() async {\n'
        '    await permissions.camera.request();\n'
        '  }\n'
        '}\n';

    // Assert
    await assertInFile(file: _file, code: code, at: <String>['permissions.camera.request()']);
  }
}
