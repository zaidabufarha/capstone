# Mashawir (prototype)

Flutter prototype of an app for delegating everyday errands in Amman. The name is a placeholder.

## Run

Pick a device at the bottom right of VS Code and press **F5**, or:

```
flutter run
```

Test with `flutter test`, check with `flutter analyze`.

## Try the flow

1. **Get help**: pick a category, fill in the form, review the price, pay (fake).
2. **Work**: open the offer, read it, accept or decline.
3. Still in **Work**: start the task, then mark it done with a result note.
4. **Get help**: open the request and confirm completion.

The language button switches between English and Arabic.

## Structure

```
lib/domain         task entity, status rules, repository interface (plain Dart)
lib/data           in-memory repository
lib/presentation   Bloc, screens, widgets
lib/l10n           English and Arabic text (edit the .arb files)
```

`data` and `presentation` depend on `domain`; `main.dart` connects them. A Node.js backend would be a new `TaskRepository` in `data`.

## Not in the prototype

Login and OTP, real matching (declining only lets you resend to the same demo tasker), payment and deposits, chat, maps and live location, ratings and reports, admin and partner interfaces. Data resets on restart.
