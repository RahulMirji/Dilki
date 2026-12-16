// Generated from packages/contracts/openapi.yaml. Regenerate with pnpm --filter @dilki/backend contract.
import 'package:dio/dio.dart';

class DilkiAuthClient {
  DilkiAuthClient(this._dio);
  final Dio _dio;

  Future<Object?> healthLive({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/health/live',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> healthReady({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/health/ready',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> configGet({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/config',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> devicesUpsert(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/devices',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> authSendOtp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/otp/send',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> authVerifyOtp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/otp/verify',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> authRefresh(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/refresh',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<void> authLogout(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/auth/logout',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );

  }

  Future<Object?> authGetSession({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/session',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> accountGetDeletion({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/account/deletion',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> accountDelete({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/account/delete',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> accountRestore({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/account/restore',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> authSendAccountStepUp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/step-up/send',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> authVerifyAccountStepUp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/step-up/verify',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetSpin({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/spin',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletSpin(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/spin',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetRewards({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/rewards',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletCreateRechargeQuote(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/recharge-quotes',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetPricing({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/pricing',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetStore({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/store',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetBalance({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletListOrders({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/orders',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletCreateOrder(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/orders',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletCloseCheckout(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/orders/${Uri.encodeComponent(id)}/checkout/close',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletVerifyOrder(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/orders/${Uri.encodeComponent(id)}/verify',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetOrder(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/orders/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletListTransactions({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/transactions',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetTransaction(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/transactions/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetOffer({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/offer',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletReceiptEmailChallenge(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/receipts/email-challenges',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletReceiptEmailVerify(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/receipts/email-challenges/${Uri.encodeComponent(id)}/verify',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletExportReceipts(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/receipts/export',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> walletGetReceiptExport(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/wallet/receipts/exports/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostListEarnings({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/earnings',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> notificationPreferencesGet({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/notification-preferences',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> notificationPreferencesUpdate(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/notification-preferences',
      data: body,
      options: Options(method: 'PATCH', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> noticesList({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/notices',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetFinancialKyc({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/kyc',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSubmitFinancialKyc(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/kyc',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostAttachKycDocument(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/kyc/documents',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetPayoutMethod({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/payout-method',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSavePayoutMethod(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/payout-method',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostFindPayoutMethodByRequest(String key, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/payout-method/by-request/${Uri.encodeComponent(key)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostPreparePayoutMethod(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/payout-method/intents',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetWithdrawalOptions({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals/options',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostQuoteWithdrawal(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals/quote',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostPrepareWithdrawal(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals/intents',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostListWithdrawals({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostCreateWithdrawal(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostFindWithdrawalByRequest(String key, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals/by-request/${Uri.encodeComponent(key)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetWithdrawal(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/withdrawals/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> uploadsSignAvatar(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/uploads/sign',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> uploadsComplete(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/uploads/${Uri.encodeComponent(id)}/complete',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> uploadsGet(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/uploads/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<ResponseBody?> uploadsGetAvatarImage(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<ResponseBody>(
      '/uploads/${Uri.encodeComponent(id)}/image',

      options: Options(responseType: ResponseType.stream, method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> legalGetDocument(String type, {Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/legal/${Uri.encodeComponent(type)}',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> legalAcceptDocuments(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/legal/accept',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<void> usersCheckNickname(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/users/nickname/check',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<Object?> usersCreateProfile(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/profile',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersSetRole(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/role',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersSavePermissions(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/permissions',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersSetGender(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/gender',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersGetMe({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/me',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersUpdateMe(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/me',
      data: body,
      options: Options(method: 'PATCH', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> profileGetOptions({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/profile/options',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> shellGetSummary({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/shell/summary',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatsList({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatsOpen(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatWithPeer(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/peer/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<ResponseBody?> chatGetPeerPhoto(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<ResponseBody>(
      '/chats/${Uri.encodeComponent(id)}/peer-photo',

      options: Options(responseType: ResponseType.stream, method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatMessagesList(String id, {Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}/messages',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatMessagesSend(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}/messages',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatUpdate(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}',
      data: body,
      options: Options(method: 'PATCH', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatDelete(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}',

      options: Options(method: 'DELETE', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatRead(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}/read',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatDelivered(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/chats/${Uri.encodeComponent(id)}/delivered',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatPreferencesGet({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/chat-preferences',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatPreferencesUpdate(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/chat-preferences',
      data: body,
      options: Options(method: 'PATCH', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatRequestsList({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/chat-requests',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatRequestAccept(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/chat-requests/${Uri.encodeComponent(id)}/accept',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> chatRequestDecline(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/chat-requests/${Uri.encodeComponent(id)}/decline',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> blocksList({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/blocks',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> blocksCreate(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/blocks',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<void> blocksDelete(String userId, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/blocks/${Uri.encodeComponent(userId)}',

      options: Options(method: 'DELETE', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<Object?> discoveryGetHome({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/home',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> discoveryGetHostsPresence({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/hosts/presence',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> discoveryListHosts({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/hosts',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> discoveryGetFilters({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/hosts/filters',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<ResponseBody?> discoveryGetHostPhoto(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<ResponseBody>(
      '/hosts/${Uri.encodeComponent(id)}/photo',

      options: Options(responseType: ResponseType.stream, method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> discoveryGetHostProfile(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/hosts/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsCreate(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsQuickMatch(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/quick-match',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsCancelQuickMatch(String attempt, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/quick-match/${Uri.encodeComponent(attempt)}/cancel',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<void> callsSubmitRating(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/rating',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<Object?> callsActive({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/active',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsMediaState(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/media-state',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsGetPaidSummary(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/summary',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsGet(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<ResponseBody?> callsGetPeerPhoto(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<ResponseBody>(
      '/calls/${Uri.encodeComponent(id)}/peer-photo',

      options: Options(responseType: ResponseType.stream, method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsAccept(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/accept',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsDecline(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/decline',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsEnd(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/end',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsRequestVideo(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/upgrade-video',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsAcceptVideo(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/upgrade-video/accept',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsDeclineVideo(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/upgrade-video/decline',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> callsCancelVideo(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/calls/${Uri.encodeComponent(id)}/upgrade-video/cancel',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<void> hostsFavorite(String id, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/hosts/${Uri.encodeComponent(id)}/favorite',

      options: Options(method: 'PUT', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<void> hostsUnfavorite(String id, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/hosts/${Uri.encodeComponent(id)}/favorite',

      options: Options(method: 'DELETE', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<Object?> verificationScriptLanguages({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/verification/script-languages',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> verificationChallenge({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/verification/challenge',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSubmitVerification(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/verification',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostVerificationStatus({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/verification/status',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetEarningWallet({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/wallet',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetLanguages({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/languages',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSetLanguages(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/languages',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetTutorial({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/tutorial',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostAcceptTerms(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/terms/accept',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetAvailability({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/availability',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSetAvailability(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/availability',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostListCalls({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/calls',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetStats({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/stats',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostGetLeaderboard({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/leaderboard',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> hostSetLeaderboardVisibility(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/host/leaderboard/visibility',
      data: body,
      options: Options(method: 'PUT', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> reportsGetTarget({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/reports/target',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> reportsCreate(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/reports',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> strikesGetPending({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/strikes/pending',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> strikesAcknowledge(String id, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/strikes/${Uri.encodeComponent(id)}/ack',

      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> helpListArticles({Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/help/articles',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<void> helpSubmitFeedback(String id, Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/help/articles/${Uri.encodeComponent(id)}/feedback',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );

  }

  Future<Object?> safetyGetResources({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/safety',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> appGetInfo({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/app-info',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }
}
