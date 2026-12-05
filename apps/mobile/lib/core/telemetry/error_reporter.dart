import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where uncaught errors go (review M-05). Debug builds print them. Crashlytics or Sentry
/// (plan §8.3, not in scope yet) implement this interface; the hooks stay as they are.
abstract interface class ErrorReporter {
  /// [source] says where the error surfaced (`flutter`, `platform`, `provider <name>`).
  void report(Object error, StackTrace? stack, {required String source, bool fatal = false});
}

/// Prints to the console. The release default until a crash reporter is chosen.
class ConsoleErrorReporter implements ErrorReporter {
  const ConsoleErrorReporter();

  @override
  void report(Object error, StackTrace? stack, {required String source, bool fatal = false}) {
    debugPrint('[$source${fatal ? ', fatal' : ''}] $error');
    if (stack != null) debugPrintStack(stackTrace: stack);
  }
}

final errorReporterProvider = Provider<ErrorReporter>((ref) => const ConsoleErrorReporter());

/// Expected failures that a screen already shows as one of its states (offline, a server
/// error code, a cancelled call). Everything else is worth a report, including contract
/// errors, which plan §5.2 says are logged.
bool isExpectedFailure(Object error) =>
    error is NetworkFailure || error is ApiFailure || error is CancelledFailure || error is StorageFailure;

/// Reports providers that fail with an unexpected error.
final class ReportingProviderObserver extends ProviderObserver {
  const ReportingProviderObserver(this._reporter);

  final ErrorReporter _reporter;

  @override
  void providerDidFail(ProviderObserverContext context, Object error, StackTrace stackTrace) {
    if (isExpectedFailure(error)) return;
    final provider = context.provider;
    _reporter.report(error, stackTrace, source: 'provider ${provider.name ?? provider.runtimeType}');
  }
}

/// Installs the global hooks once, in `main()` (review M-05): framework errors, uncaught
/// async errors, and a branded box instead of the gray release error widget.
void installErrorHooks(ErrorReporter reporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    reporter.report(
      details.exception,
      details.stack,
      source: details.library == null ? 'flutter' : 'flutter ${details.library}',
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack, source: 'platform', fatal: true);
    return true;
  };
  if (kReleaseMode) ErrorWidget.builder = (details) => const ReleaseErrorBox();
}

/// What a widget that failed to build shows in release: the app background, no text (there
/// is no localization context to rely on at that point).
class ReleaseErrorBox extends StatelessWidget {
  const ReleaseErrorBox({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(color: AppColors.cream, child: SizedBox.expand());
}
