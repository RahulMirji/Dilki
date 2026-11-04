import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/features/chat/conversation/data/chat_socket.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:frndu_mobile/features/chat/data/chat_repository.dart';
import 'package:frndu_mobile/features/home/data/feed_repository.dart';
import 'package:frndu_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:frndu_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:frndu_mobile/features/hosts/data/hosts_models.dart';
import 'package:frndu_mobile/features/hosts/data/hosts_repository.dart';
import 'package:frndu_mobile/features/match/data/match_repository.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:frndu_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:frndu_mobile/features/onboarding/role/data/role_api.dart';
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
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';
import 'package:frndu_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The feed saves its answers for offline use; the contract test has no preferences to save into.
class _FakePrefs extends Mock implements SharedPreferencesAsync {}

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

  test('13 offer popup: the default offer parses', () async {
    final offer = await OfferRemote(dio).current();
    expect(offer!.kind, OfferKind.firstRecharge);
    expect(offer.discountPercent, 40);
    expect(offer.expiresAt, isNotNull);
  });

  test('69 leaderboard: the top 10 and the host outside it', () async {
    final board = await LeaderboardRemote(dio).today();
    expect(board.entries.map((e) => e.rank), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect([board.me.rank, board.me.toNext], [14, 120]);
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

  test('13 home, feed and presence: the feed pages through, filters narrow it, presence names every host', () async {
    final prefs = _FakePrefs();
    when(() => prefs.setString(any(), any())).thenAnswer((_) async {});
    final repo = FeedRemote(dio, prefs);
    final home = await repo.home();
    expect(home.nickname, 'Aarav');
    expect(home.categories, FeedCategory.values);
    expect(home.banners, isNotEmpty);
    const all = FeedFilters();
    final first = await repo.hosts(category: FeedCategory.popular, filters: all);
    expect(first.featured, hasLength(3));
    expect(first.items, hasLength(4));
    final seen = {...first.featured.map((h) => h.id), ...first.items.map((h) => h.id)};
    var cursor = first.nextCursor;
    while (cursor != null) {
      final page = await repo.hosts(category: FeedCategory.popular, filters: all, cursor: cursor);
      expect(page.featured, isEmpty, reason: 'the carousel is on the first page only');
      expect(page.items.where((h) => seen.contains(h.id)), isEmpty, reason: 'a host is on one page only');
      seen.addAll(page.items.map((h) => h.id));
      cursor = page.nextCursor;
    }
    expect(seen, hasLength(12));
    final video = await repo.hosts(
      category: FeedCategory.video,
      filters: const FeedFilters(mode: 'VIDEO', languages: ['kn']),
    );
    final listed = [...video.featured, ...video.items];
    expect(listed, isNotEmpty);
    expect(listed.every((h) => h.videoRate != null && h.languages.contains('Kannada')), isTrue);
    final presence = await repo.presence(seen.toList());
    expect(presence.keys, unorderedEquals(seen));
  });
  test('14 and 16: filters, search, the host profile, favorite and the recent searches', () async {
    final repo = HostsRemote(dio);
    final filters = await repo.filters();
    expect(filters.languages.map((l) => l.code), contains('hi'));
    expect(filters.ageGroups, isNull);
    final found = await repo.search('priy', CallModeFilter.all);
    expect(found.map((h) => h.name), ['Priya']);
    final profile = await repo.profile(found.single.id);
    expect(profile.photos, isNotEmpty);
    expect(profile.reviewCount, greaterThan(0));
    expect(profile.favorite, isFalse);
    await repo.setFavorite(profile.id, favorite: true);
    expect((await repo.profile(profile.id)).favorite, isTrue);
    await repo.setFavorite(profile.id, favorite: false);
    expect((await repo.profile(profile.id)).favorite, isFalse);
    expect((await repo.filters()).recentSearches, contains('priy'));
    await repo.clearRecentSearches();
    expect((await repo.filters()).recentSearches, isEmpty);
    await expectLater(
      repo.profile('HST-999'),
      throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'HOST_NOT_FOUND')),
    );
  });
  test('00 shell: the summary of the signed-in user parses', () async {
    final summary = await ShellRemote(dio).summary();
    expect(summary.nickname, 'Aarav');
    expect(summary.isApprovedHost, isFalse);
    expect(summary.availableEarnings, isNull);
    expect(summary.unreadChats, 2);
  });
  test('13.1 and 15: the quote, a match that finds a ringing call, and a cancelled match', () async {
    final repo = MatchRemote(dio);
    final quote = await repo.quote();
    expect(quote.video.coversMinutes, greaterThan(0));
    final id = await repo.start(MatchMode.video, matchLanguages: true);
    expect(await repo.status(id), isA<MatchSearching>());
    expect((await repo.quote()).lastMode, MatchMode.video);
    final other = await repo.start(MatchMode.voice, matchLanguages: false);
    await repo.cancel(other);
    expect(await repo.status(other), isA<MatchCancelled>());
    final found = await _until(() => repo.status(id), (s) => s is MatchFound);
    // 17 reads the call the match started.
    final call = await dio.get<Object?>('/calls/${(found as MatchFound).callId}');
    expect(call.statusCode, 200);
  });
  test('05 HOST, 06: the profile save sends a host on to 07', () async {
    await RoleApi(dio).save(IntendedRole.host);
    final session = await ProfileApi(dio).save(
      ProfileSubmission(
        nickname: 'Priya_22',
        dateOfBirth: DateTime(1998, 3, 12),
        stateCode: 'KA',
        languageCodes: const ['hi'],
      ),
    );
    expect(session.onboardingStep, OnboardingStep.hostVerification);
    expect(session.role, UserRole.host);
  });
  test('07, 09A, 08, 10: the host application from the method to the waiting screen', () async {
    final repo = VerificationRemote(dio, Dio());
    expect(await repo.applicationStatus(), ApplicationStatus.none);
    final languages = await repo.languages();
    expect(languages.options.length, greaterThan(languages.max));
    expect(languages.selected, isNotEmpty);
    await repo.saveLanguages(['ta', 'te']);
    expect((await repo.languages()).selected, ['ta', 'te']);
    final scripts = await repo.scriptLanguages();
    expect(scripts.options.map((o) => o.code), ['hi', 'en', 'kn', 'ta', 'te']);
    expect(scripts.defaultCode, 'hi');
    final challenge = await repo.challenge('en');
    expect(challenge.language, 'en');
    expect(challenge.sentences, hasLength(3));
    expect(challenge.duration, const Duration(seconds: 15));
    expect(challenge.attemptsLeft, 3);
    final progress = <double>[];
    await repo.submitVideo(
      challengeId: challenge.challengeId,
      bytes: Uint8List.fromList(List.filled(2048, 7)),
      contentType: 'video/mp4',
      onProgress: progress.add,
    );
    expect(progress, isNotEmpty);
    expect(await repo.applicationStatus(), ApplicationStatus.pending);
    expect((await repo.challenge('hi')).attemptsLeft, 2);
    final status = await HostStatusRemote(dio).status();
    expect(status, isA<VerificationPending>().having((s) => s.takingLonger, 'takingLonger', isFalse));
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

/// Reads [read] until [done] accepts the answer (a search or a scan takes a few seconds on the mock).
Future<T> _until<T>(Future<T> Function() read, bool Function(T) done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 12));
  while (true) {
    final value = await read();
    if (done(value)) return value;
    if (DateTime.now().isAfter(deadline)) fail('the mock did not reach the expected answer in time, last: $value');
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
