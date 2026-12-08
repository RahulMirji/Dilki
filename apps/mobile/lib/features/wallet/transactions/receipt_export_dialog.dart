import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/receipt_exports_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showReceiptExportDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const ReceiptExportDialog());

class ReceiptExportDialog extends ConsumerStatefulWidget {
  const ReceiptExportDialog({super.key});

  @override
  ConsumerState<ReceiptExportDialog> createState() => _ReceiptExportDialogState();
}

class _ReceiptExportDialogState extends ConsumerState<ReceiptExportDialog> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  ReceiptEmailChallenge? _challenge;
  ReceiptExport? _export;
  AppFailure? _failure;
  Timer? _resendTimer;
  bool _busy = false;
  bool _resendReady = true;

  @override
  void initState() {
    super.initState();
    unawaited(
      Future.microtask(() async {
        if (!mounted) return;
        final id = ref.read(receiptExportsRepositoryProvider).lastExportId;
        if (id != null) await _checkStatus(id);
      }),
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run<T>(
    Future<T> Function(ReceiptExportsRepository repository) request,
    void Function(T result) accept,
  ) async {
    if (_busy) return;
    final account = ref.read(chatAccountProvider);
    final repository = ref.read(receiptExportsRepositoryProvider);
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final result = await request(repository);
      if (mounted && ref.read(chatAccountProvider) == account) setState(() => accept(result));
    } on Object catch (error) {
      if (mounted && ref.read(chatAccountProvider) == account) setState(() => _failure = AppFailure.from(error));
    } finally {
      if (mounted && ref.read(chatAccountProvider) == account) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim()) || _email.text.trim().length > 254) {
      setState(() => _failure = const ContractFailure('Invalid receipt email'));
      return;
    }
    await _run((repository) => repository.sendCode(_email.text), (challenge) {
      _challenge = challenge;
      _code.clear();
      _resendReady = false;
      _resendTimer?.cancel();
      _resendTimer = Timer(challenge.resendAfter, () {
        if (mounted) setState(() => _resendReady = true);
      });
    });
  }

  Future<void> _verifyAndQueue() async {
    final challenge = _challenge;
    if (challenge == null || !RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(() => _failure = const ContractFailure('Invalid receipt verification code'));
      return;
    }
    await _run((repository) => repository.verifyAndQueue(challenge.id, _code.text), (result) => _export = result);
  }

  Future<void> _checkStatus(String id) => _run((repository) => repository.status(id), (result) => _export = result);

  void _newExport() {
    if (_busy) return;
    _resendTimer?.cancel();
    setState(() {
      _export = null;
      _challenge = null;
      _failure = null;
      _resendReady = true;
      _email.clear();
      _code.clear();
    });
  }

  String _statusMessage(AppLocalizations l, ReceiptExport export) => switch (export.state) {
    ReceiptExportState.queued || ReceiptExportState.processing => l.receiptQueued,
    ReceiptExportState.accepted => export.captured ? l.receiptCaptured : l.receiptAccepted,
    ReceiptExportState.empty => l.receiptEmpty,
    ReceiptExportState.review => l.receiptReview,
    ReceiptExportState.failed || ReceiptExportState.cancelled => l.receiptFailed,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repository = ref.watch(receiptExportsRepositoryProvider);
    ref.listen<String?>(chatAccountProvider, (previous, next) {
      if (previous != next) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
        });
      }
    });
    final export = _export;
    final failure = _failure;
    final errorMessage = failure is ApiFailure && failure.message?.trim().isNotEmpty == true
        ? failure.message!
        : l.txExportFailed;
    return AlertDialog(
      title: Text(l.receiptExportTitle),
      scrollable: true,
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (export != null) ...[
              Text(_statusMessage(l, export)),
              if (export.maskedDestination case final destination?) ...[const SizedBox(height: 8), Text(destination)],
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy ? null : () => _checkStatus(export.id),
                child: Text(l.receiptCheckStatus),
              ),
              if (const {
                ReceiptExportState.accepted,
                ReceiptExportState.empty,
                ReceiptExportState.failed,
                ReceiptExportState.cancelled,
              }.contains(export.state))
                TextButton(onPressed: _busy ? null : _newExport, child: Text(l.receiptNewExport)),
            ] else if (repository.hasPendingRequest) ...[
              Text(l.receiptFailed),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run((repository) => repository.queuePending(), (result) => _export = result),
                child: Text(l.receiptRetry),
              ),
            ] else ...[
              TextField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                textCapitalization: TextCapitalization.none,
                maxLength: 254,
                decoration: InputDecoration(labelText: l.receiptEmailLabel, counterText: ''),
                onChanged: (_) {
                  if (_challenge != null) setState(() => _challenge = null);
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _busy || !_resendReady ? null : _sendCode, child: Text(l.receiptSendCode)),
              if (_challenge case final challenge?) ...[
                const SizedBox(height: 12),
                Text(l.receiptCodeSent),
                Text(challenge.maskedDestination),
                const SizedBox(height: 8),
                TextField(
                  controller: _code,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 6,
                  decoration: InputDecoration(labelText: l.receiptCodeLabel, counterText: ''),
                  onSubmitted: (_) {
                    if (!_busy) unawaited(_verifyAndQueue());
                  },
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _busy ? null : _verifyAndQueue, child: Text(l.receiptVerifyAndQueue)),
              ],
            ],
            if (failure != null) ...[
              const SizedBox(height: 12),
              Text(errorMessage, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (_busy) ...[const SizedBox(height: 16), const LinearProgressIndicator()],
          ],
      ),
      actions: [TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(l.receiptClose))],
    );
  }
}
