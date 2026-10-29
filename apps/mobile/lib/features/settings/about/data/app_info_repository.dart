import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

/// A legal document 63 links to: [type] is what 68 loads (`GET /legal/{type}`), [title] its row.
class LegalLink {
  const LegalLink({required this.type, required this.title});

  final String type;
  final String title;
}

/// `GET /v1/app-info` (draft contract: `tool/mock_api/modules/notif_help.md`): who runs the app,
/// whom to contact, and the legal documents. Nothing here is ever hardcoded in the app.
class AppInfo {
  const AppInfo({
    required this.latestVersion,
    required this.companyName,
    required this.grievanceEmail,
    required this.supportEmail,
    required this.legal,
    required this.licencesUrl,
  });

  factory AppInfo.fromJson(Json j) {
    final rawLegal = j.raw['legal'];
    if (rawLegal is! List) throw const ContractFailure('"legal" must be a list');
    final legal = [
      for (final (i, item) in rawLegal.indexed)
        () {
          final lj = Json.of(item, '"legal[$i]"');
          final type = lj.str('type');
          final title = lj.str('title');
          if (type.isEmpty || title.isEmpty) throw ContractFailure('"legal[$i]" needs a type and a title');
          return LegalLink(type: type, title: title);
        }(),
    ];
    final company = j.obj('company').str('name');
    if (company.trim().isEmpty) throw const ContractFailure('"company.name" is empty');
    String? email(String key) {
      final v = j.objOrNull(key)?.strOrNull('email');
      return v == null || v.trim().isEmpty ? null : v;
    }

    final latest = j.strOrNull('latest_version');
    final licences = j.strOrNull('licences_url');
    return AppInfo(
      latestVersion: latest == null || latest.isEmpty ? null : latest,
      companyName: company,
      grievanceEmail: email('grievance_officer'),
      supportEmail: email('support'),
      legal: legal,
      licencesUrl: licences == null || Uri.tryParse(licences)?.hasScheme != true ? null : licences,
    );
  }

  /// Null when the server does not say (the update check then reports nothing new).
  final String? latestVersion;
  final String companyName;
  final String? grievanceEmail;
  final String? supportEmail;
  final List<LegalLink> legal;

  /// Null hides the Open-source licences row.
  final String? licencesUrl;
}

abstract interface class AppInfoRepository {
  Future<AppInfo> load();
}

class AppInfoRemote implements AppInfoRepository {
  AppInfoRemote(this._dio);

  final Dio _dio;

  @override
  Future<AppInfo> load() async {
    try {
      final res = await _dio.get<Object?>('/app-info');
      return AppInfo.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final appInfoRepositoryProvider = Provider<AppInfoRepository>((ref) => AppInfoRemote(ref.watch(dioProvider)));

/// The id support asks for: this install's `X-Device-Id`. Behind a provider so tests can fake it.
final diagnosticIdProvider = Provider<Future<String> Function()>((ref) => ref.watch(secureStoreProvider).deviceId);
