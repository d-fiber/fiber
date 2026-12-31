# Example

[`services/`](https://github.com/d-fiber/fiber/tree/main/services/backend/example/services) is the services package of a small scribe project, a todo list whose services read every capability of `fiber_backend_services`: the database, the realtime, the cache, the queue, the mail, the SMS, the cron, a bucket and the accounts. It declares them in `example.alchemy/`, and `scribe generate` wrote its `lib/gen/`.

A service, marked `@Service`, which pushes a job on the queue `reminders` the project declares:

```dart
import 'package:fiber_backend_services/fiber_backend_services.dart';
import 'package:services_example_services/gen/capabilities/database.dart';
import 'package:services_example_services/gen/capabilities/queue.dart';
import 'package:services_example_services/models/reminder.dart';

/// The reminders of open todos, which the queue `reminders` delivers by
/// mail and by SMS.
abstract interface class ReminderService {
  /// Reminds [email] and [phone] of [todo] once [delay] passed, and answers
  /// the job that will.
  ///
  /// Throws an [ArgumentError] for a [phone] that is not a number in
  /// international form.
  Future<JobId<Reminder>> remind({required Todo todo, required String email, required String phone, Duration? delay});
}

/// The [ReminderService] of the server, on the queue `reminders`.
@Service()
final class ReminderServiceImpl extends ServiceImpl implements ReminderService {
  @override
  Future<JobId<Reminder>> remind({required Todo todo, required String email, required String phone, Duration? delay}) {
    final number = internationalNumber(phone);
    return push(todo: todo, email: email, phone: number, delay: delay);
  }
}

extension on ReminderServiceImpl {
  String internationalNumber(String phone) =>
      normalizePhone(phone) ?? (throw ArgumentError.value(phone, 'phone', 'is not an international number'));

  Future<JobId<Reminder>> push({required Todo todo, required String email, required String phone, Duration? delay}) =>
      Queue.reminders.push(
        Reminder(todoId: todo.id, title: todo.title, email: email, phone: phone),
        delay: delay,
      );
}
```

The cron `purgeDone`, a function the declaration names, which deletes the todos that are done:

```dart
import 'package:fiber_backend_services/fiber_backend_services.dart';
import 'package:services_example_services/gen/capabilities/database.dart';

/// Deletes the todos that are done, every night at three, as the cron
/// `purgeDone` declares.
///
/// Throws the [Refusal] of the table when the delete is refused, so that the
/// cron tries again.
Future<void> purgeDone(CronRun run) async {
  final result = await Database.todos.unscoped(run.system).where((todo) => todo.done.eq(true)).delete();
  if (result case Rejected(:final refusal)) throw refusal;
}
```

The routes that serve these services live in the example backend of the repository, [`example/backend`](https://github.com/d-fiber/fiber/tree/main/example/backend), on `fiber_backend`.
