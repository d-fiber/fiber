# Example

The example backend of the repository, [`example/backend`](https://github.com/d-fiber/fiber/tree/main/example/backend), serves a todo list on `fiber_backend`, with the services of the [services example](https://github.com/d-fiber/fiber/tree/main/services/backend/example/services) of `fiber_backend_services`.

Its routes, in `lib/todos/index.dart`, answer `GET /todos` and `POST /todos` through the generated `Services`:

```dart
import 'package:fiber_backend/server.dart';
import 'package:services_example_services/gen/capabilities/database.dart' show Todo;
import 'package:services_example_services/gen/services.dart';

/// Answers `GET /todos` with the todos still to do, oldest first.
final class TodosGet extends Get<void> {
  @override
  Future<Result<List<Todo>>> call(RequestContext<void> context) async => Ok(value: await Services.todos.todo.pending());
}

/// Adds the todo of `POST /todos`, whose body is `{"title": "..."}`, and
/// answers it with 201.
final class TodosPost extends Post<Map<String, Object?>> {
  @override
  Future<Result<Todo>> call(RequestContext<Map<String, Object?>> context) async {
    final title = context.body['title'];
    if (title is! String || title.trim().isEmpty) {
      return const Failure(Refusal.invalid(message: 'A todo needs a title.', field: 'title'));
    }
    return Ok(value: await Services.todos.todo.add(title.trim()), status: 201);
  }
}
```

Its server, as `scribe build` generates it, reads the services only through the `ServerServices` that `Services.server()` answers, so `fiber_backend` never depends on `fiber_backend_services`:

```dart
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
```
