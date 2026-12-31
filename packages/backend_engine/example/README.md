# Example

A scribe project does not declare `fiber_backend_engine`: it comes with `fiber_backend`, in the backend package, and with `fiber_backend_services`, in the services package. Both re-export the types a project reads, so a route and a service use them without importing this package.

A limit of ten calls a minute, named so that every path of a route shares it, and the status the decision of the engine gives for one caller:

```dart
import 'package:fiber_backend_engine/fiber_backend_engine.dart';

/// Ten sign-ins a minute for one caller, and none while the counters are out.
const signIn = RateLimit(key: 'SignIn', limit: 10, window: Duration(minutes: 1), isFailOpen: false);

/// The status a route answers a caller of [ip] with: 503 when Valkey is out of reach, since this limit fails
/// closed, 429 over the limit, 200 otherwise.
Future<int> statusOf(String ip) async => switch (await RateLimiter.port(signIn, 'ip:$ip')) {
  Limited(isLimiterDown: true) => 503,
  Limited() => 429,
  Allowed() => 200,
};
```

The example backend of the repository, [`example/backend`](https://github.com/d-fiber/fiber/tree/main/example/backend), serves routes on `fiber_backend` with the services of `fiber_backend_services`, both on this engine.
