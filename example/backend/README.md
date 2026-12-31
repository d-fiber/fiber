# backend

The `backend/` package of an example scribe project, a todo list. Its services are those of [services_example_services](../../services/backend/example/services), the example of fiber_backend_services, so the two packages together are one project: the routes here, the services and their capabilities there.

The package shows how the two sides meet without depending on each other:

- `lib/todos/index.dart` holds the routes of `/todos`, which read `Services.todos.todo`.
- `bin/server.dart` is the server, as `scribe build` generates it. Its `services` getter answers `Services.server()`, the `ServerServices` of fiber_backend_engine that fiber_backend_services implements, so fiber_backend never declares fiber_backend_services.

The package declares only `fiber_backend` and its services package. Its tests also declare `fiber_backend_services` and `fiber_backend_engine`, because `test/support/project_server.dart` starts a server on capabilities it declares itself.

## Running the tests

The tests compile `test/support/project_server.dart` and start it on the stack defined in `tool/dev/compose.yaml`: Postgres, Valkey, SeaweedFS, the Cloud Storage emulator and Mailpit.

```sh
bash ../../.github/scripts/packages.sh link example/backend
docker compose -f tool/dev/compose.yaml up -d --wait
set -a
. tool/dev/compose.env
set +a
dart pub get
dart test
```
