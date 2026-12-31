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

import 'package:backend/todos/index.dart';
import 'package:fiber_backend/server.dart';
import 'package:services_example_services/gen/project.dart';
import 'package:services_example_services/gen/services.dart';

/// The server of the project, as `scribe build` generates it in
/// `build/bin/app.dart`: what the project declares, and nothing else.
///
/// The server reads the services of the project only through
/// [ServerServices], which the generated `Services.server()` answers, so
/// fiber_backend never depends on fiber_backend_services.
final class App extends ScribeServer {
  const App();

  @override
  ServerServices get services => Services.server(migrations: '../../services/backend/example/services/migrations');

  @override
  void registerModels() => registerProjectModels();

  @override
  List<ScribeRoute> scribeRoutes() => [
    ScribeRoute(pattern: '/todos', endpoints: Endpoints([TodosGet(), TodosPost()])),
  ];

  @override
  Handler routes() => RouteTable(scribeRoutes()).call;
}

/// Serves [App] in production, on `PORT` or 8080.
Future<void> main() => const App().run(const ProductionMode());
