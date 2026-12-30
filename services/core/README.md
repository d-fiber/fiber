# fiber_core_services

The services of a Fiber program, shared by the app and the backend: the `@Service` annotation, `ServiceImpl`, the base of every service, and the scope that creates the services in order and disposes of them in the reverse order.

A program does not depend on this package directly. It comes with:

- [`fiber_app_services`](https://pub.dev/packages/fiber_app_services), for a Flutter app, whose builder writes the `Services` of the app;
- `fiber_backend_services`, for a server, whose `Services` `scribe generate` writes.

Both export what a service is written with, so a service reads the same on both sides.

## A service

```dart
import 'package:fiber_app_services/fiber_app_services.dart'; // or fiber_backend_services

abstract interface class RateService {
  double rateOf(String currency);
}

@Service()
final class RateServiceImpl extends ServiceImpl implements RateService {
  final Map<String, double> _rates = {};
  Timer? _refresh;

  @override
  double rateOf(String currency) => _rates[currency] ?? 1;

  @override
  Future<void> initialize() async {
    await _load();
    _refresh = Timer.periodic(const Duration(hours: 1), (_) => _load());
  }

  @override
  void dispose() => _refresh?.cancel();
}
```

- `initialize()` runs once, before anything reads the service. The services it needs are ready before it runs.
- `isInitialized` is `true` once it completed, and `false` again once the services are disposed of.
- `dispose()` runs when `Services.dispose()` stops the services. The last service created is disposed of first, so a service can still use the services it needs while it releases.

`@Service()` options:

| Option | Effect |
| --- | --- |
| `name` | the getter in `Services`, in snake_case |
| `isLazy` | created on the first read of its getter |
| `order` | starts before (smaller) or after (larger) the services that do not need it |
| `isInternal` | no getter, only given to the services that need it |
| `isTraced` | each call timed, where the generator times calls |

## Generated code

`package:fiber_core_services/generated.dart` holds what the generated `Services` is made of: a `ServiceScope` and one `ServiceSlot` per service. Only generators and generated code import it.

```dart
abstract final class Services {
  static final ServiceScope _scope = ServiceScope();
  static final ServiceSlot<RateService> _rate = _scope.slot();

  static Future<void> initialize() => _scope.initialize(() async {
    final $rate = RateServiceImpl();
    await _rate.start(service: $rate, implementation: $rate);
  });

  static Future<void> dispose() => _scope.dispose();

  static RateService get rate => _rate.service;
}
```

## License

Proprietary, see [LICENSE](https://github.com/d-fiber/fiber_core_services/blob/main/LICENSE).
