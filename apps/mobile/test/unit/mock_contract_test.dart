import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/chat/conversation/data/chat_socket.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:frndu_mobile/features/chat/data/chat_repository.dart';
import 'package:frndu_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:frndu_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:frndu_mobile/features/payouts/data/kyc_repository.dart' as kyc51;
import 'package:frndu_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:frndu_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:frndu_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:frndu_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:frndu_mobile/features/safety/data/blocks_repository.dart';
import 'package:frndu_mobile/features/safety/data/safety_repository.dart';
import 'package:frndu_mobile/features/safety/report/data/report_repository.dart';
import 'package:frndu_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:frndu_mobile/features/settings/data/deletion_repository.dart';
import 'package:frndu_mobile/features/settings/data/my_profile.dart';
import 'package:frndu_mobile/features/settings/help/data/help_repository.dart';
import 'package:frndu_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Phase 4 repositories against the real mock server (tool/mock_api), default scenarios.
/// Unit tests fake each repository's HTTP answer; this checks the app's parsers and the mock's
/// answers agree, so no screen fails on the mock because the two drifted apart.
void main() {
  final node = Platform.environment['FRNDU_NODE'] ?? 'node';
  final hasNode = () {
    try {
      return Process.runSync(node, ['--version']).exitCode == 0;
    } on ProcessException {
      return false;
    }
  }();
  if (!hasNode) {
    test('mock contract', () {}, skip: 'needs Node 22: put node on the PATH or set FRNDU_NODE');
    return;
  }

  late Process server;
  late Dio dio;
  late String base;
  late String mockRoot;

  setUpAll(() async {
    final state = File('${Directory.systemTemp.createTempSync('frndu_mock').path}/scenario.json');
    server = await Process.start(
      node,
      ['tool/mock_api/server.mjs'],
      environment: {'PORT': '0', 'HOST': '127.0.0.1', 'MOCK_STATE_FILE': state.path},
    );
    final port = Completer<int>();
    server.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      final m = RegExp(r'http://127\.0\.0\.1:(\d+)').firstMatch(line);
      if (m != null && !port.isCompleted) port.complete(int.parse(m.group(1)!));
    });
    server.stderr.transform(utf8.decoder).listen((e) => port.isCompleted ? null : port.completeError(e));
    mockRoot = 'http://127.0.0.1:${await port.future.timeout(const Duration(seconds: 15))}';
    base = '$mockRoot/v1';
    dio = Dio(BaseOptions(baseUrl: base, headers: {'Authorization': 'Bearer mock-access-contract'}));
    SharedPreferences.setMockInitialValues({});
  });

  tearDownAll(() async {
    server.kill();
    await server.exitCode;
  });

  Future<void> reset() => Dio().post<Object?>('$mockRoot/__mock/reset');

  setUp(reset);

  test('27 chat list: chats, mute, delete, requests, accept, decline, notices', () async {
    final repo = ChatRemote(dio, ChatListCache(SharedPreferences.getInstance), () => 'acct');
    final page = await repo.chats();
    expect(page.items, isNotEmpty);
    final id = page.items.first.id;
    await repo.setMuted(id, muted: true);
    await repo.setMuted(id, muted: false);
    final requests = await repo.requests();
    expect(requests.items, isNotEmpty);
    expect(await repo.accept(requests.items.first.id), isNotEmpty);
    await repo.decline(requests.items.last.id);
    expect((await repo.notices()).items, isNotEmpty);
    await repo.delete(id);
  });

  test('28 conversation: messages, send, mute, clear, block, unblock', () async {
    final repo = ConversationRemote(dio);
    final page = await repo.messages('C-1');
    expect(page.items, isNotEmpty);
    final sent = await repo.send('C-1', clientMsgId: repo.newClientMsgId(), text: 'Hello');
    expect(sent.message.text, 'Hello');
    expect((await repo.mute('C-1', MuteDuration.eightHours)).muted, isTrue);
    await repo.clear('C-1');
    await repo.block(page.meta.peer.id);
    await repo.unblock(page.meta.peer.id);
  });

  test('28 live: the socket delivers delivered, typing, the reply and read after a send', () async {
    final events = SocketChatEvents(uri: socketUriFor(base), accessToken: () async => 'mock-access-contract');
    final got = <ChatEvent>[];
    final sub = events.events.listen(got.add);
    addTearDown(sub.cancel);
    // The socket authenticates before the send, so no event is missed.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final repo = ConversationRemote(dio);
    final sent = await repo.send('C-1', clientMsgId: repo.newClientMsgId(), text: 'Hi there');
    for (var i = 0; i < 40 && got.whereType<MessageStatusChanged>().length < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    // auth.ok is a resync (open threads reload over REST), then the thread's own events.
    expect(got.first, isA<ChatResync>());
    expect(got.whereType<ChatThreadEvent>().every((e) => e.chatId == 'C-1'), isTrue);
    final statuses = got.whereType<MessageStatusChanged>().toList();
    expect(statuses.map((e) => (e.messageId, e.status)), [
      (sent.message.id, MessageStatus.delivered),
      (sent.message.id, MessageStatus.read),
    ]);
    expect(got.whereType<PeerTyping>().map((e) => e.typing), [true, false]);
    expect(got.whereType<MessageArrived>().single.message.fromMe, isFalse);
  });

  test('28 block shows in 41, and 41 unblock lifts it', () async {
    final blocks = BlocksRemote(dio);
    final before = (await blocks.list()).items;
    await ConversationRemote(dio).block('H-77');
    final after = (await blocks.list()).items;
    expect(after.length, before.length + 1);
    expect(after.first.userId, 'H-77');
    await blocks.unblock('H-77');
    expect((await blocks.list()).items.length, before.length);
  });

  test('39 report: target and submit', () async {
    final repo = ReportRemote(dio);
    const subject = ReportSubject(ReportContextKind.profile, 'H-1');
    final target = await repo.target(subject);
    final id = await repo.submit(
      ReportDraft(
        targetId: target.id,
        reason: ReportReason.harassment,
        evidenceUploadIds: const [],
        comment: null,
        subject: subject,
      ),
      idempotencyKey: 'contract-1',
    );
    expect(id, isNotEmpty);
  });

  test('59 safety resources', () async {
    expect((await SafetyRemote(dio).resources()).helplines, isNotEmpty);
  });

  test('32, 33, 51: wallet, payout method, KYC status and start', () async {
    await HostWalletRemote(dio).wallet();
    final methods = PayoutMethodRemote(dio);
    await methods.current();
    await methods.save(const UpiDraft(holderName: 'Priya Sharma', pan: 'ABCDE1234F', upiId: 'priya@okaxis'));
    final kyc = await kyc51.KycRemote(dio).status();
    expect(kyc.status, kyc51.KycStatus.inReview);
  });

  test('34, 34.1, 35: KYC gate, options, quote, step-up, create, history', () async {
    final withdraw = WithdrawRemote(dio);
    // The default payout_kyc is in_review: 34 shows KYC-Blocked. Verified opens the form.
    expect(await withdraw.kycStatus(), KycStatus.inReview);
    await Dio().put<Object?>('$mockRoot/__mock/state', data: {'payout_kyc': 'verified'});
    expect(await withdraw.kycStatus(), KycStatus.verified);
    final options = await withdraw.options();
    final quote = await withdraw.quote(options.minimumDiamonds);
    expect(quote.amountDiamonds, options.minimumDiamonds);
    final stepUp = StepUpRemote(dio, StepUpPurpose.withdrawal);
    final challenge = await stepUp.send();
    final token = await stepUp.verify(challenge.id, '482915');
    final created = await withdraw.create(options.minimumDiamonds, stepUpToken: token, idempotencyKey: 'contract-wd');
    expect(created.id, isNotEmpty);
    expect((await WithdrawalHistoryRemote(dio).list()).items, isNotEmpty);
  });

  test('40, 40.1, 42: profile, edit, deletion code and delete', () async {
    final profile = MyProfileRemote(dio);
    await profile.load();
    expect((await profile.update(const ProfileChange(nickname: 'Aarav K'))).nickname, 'Aarav K');
    // 42 uses the shared step-up of 34.1; the delete carries its token.
    final stepUp = StepUpRemote(dio, StepUpPurpose.accountDeletion);
    final challenge = await stepUp.send();
    final token = await stepUp.verify(challenge.id, '482915');
    await DeletionRemote(dio).delete(stepUpToken: token);
  });

  test('60, 63, 65: notification prefs, app info, help articles and feedback', () async {
    final prefs = NotificationPrefsRemote(dio);
    await prefs.load();
    await prefs.save(const CategoryChange(NotifCategoryKey.chatMessages, false));
    await AppInfoRemote(dio).load();
    final help = HelpRemote(dio, HelpCache(SharedPreferences.getInstance, () => 'en'));
    final home = await help.articles(const HelpHome());
    expect(home.articles, isNotEmpty);
    await help.feedback(home.articles.first.id, helpful: true);
  });

  test('51 re-upload: a photographed document goes through uploads and moves KYC to In Review', () async {
    await Dio().put<Object?>('$mockRoot/__mock/state', data: {'payout_kyc': 'rejected_document'});
    final kyc = kyc51.KycRemote(dio);
    expect((await kyc.status()).reason, kyc51.KycReason.documentUnclear);
    // The scan takes 1.2 s; poll quickly so the test stays short.
    Uploader uploader() =>
        Uploader(UploadsApi(dio, Dio()), wait: (_) => Future<void>.delayed(const Duration(milliseconds: 300)));
    kyc51.CameraKycDocuments capture(PhotoPicker picker) =>
        kyc51.CameraKycDocuments(picker: picker, uploader: uploader(), dio: dio);
    // A photo the scan refuses (not the JPEG it was signed as) asks for another; KYC is unchanged.
    expect(await capture(_OnePhoto(bytes: _png)).captureAndUpload(), kyc51.KycDocumentOutcome.retake);
    expect((await kyc.status()).status, kyc51.KycStatus.rejected);
    final picker = _OnePhoto();
    expect(await capture(picker).captureAndUpload(), kyc51.KycDocumentOutcome.sent);
    expect(picker.rear, isTrue);
    expect((await kyc.status()).status, kyc51.KycStatus.inReview);
    // The host closed the camera: nothing is sent.
    expect(await capture(_OnePhoto(cancel: true)).captureAndUpload(), kyc51.KycDocumentOutcome.cancelled);
  });
}

/// The first bytes of a PNG, which the mock's scan refuses as an image/jpeg.
final _png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d]);

/// One small JPEG (or [bytes]) from the "camera", or a cancel.
class _OnePhoto implements PhotoPicker {
  _OnePhoto({this.cancel = false, this.bytes});

  final bool cancel;
  final Uint8List? bytes;
  bool rear = false;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    rear = rearCamera;
    if (cancel) return null;
    return bytes ??
        Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0xff, 0xd9]);
  }
}
