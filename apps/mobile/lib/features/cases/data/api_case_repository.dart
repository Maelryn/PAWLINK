import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/paginated.dart';
import '../../../core/map/geo_bounds.dart';
import 'case_mapper.dart';
import 'case_models.dart';
import 'case_repository.dart';
import '../../../core/i18n/app_strings.dart';

/// The live cases, read from `apps/backend`.
///
/// `GET /cases` is polled, the way the web map does it: the map is a picture of
/// the present, and a case added on another phone shows up without a socket.
class ApiCaseRepository implements CaseRepository {
  ApiCaseRepository(
    this._client, {
    required AppStrings strings,
    this.pollInterval = const Duration(seconds: 20),
  }) : _strings = strings;

  final ApiClient _client;
  final AppStrings _strings;
  final Duration pollInterval;

  /// The API caps a page at 500; one page is enough for the map.
  static const int pageSize = 200;

  @override
  Stream<List<Case>> watchCases({GeoBounds? bounds}) async* {
    var last = const <Case>[];
    while (true) {
      try {
        final page = Paginated.fromJson(
          await _client.getJson(
            '/cases',
            query: {
              'bbox': (bounds ?? GeoBounds.algeria).bbox,
              'pageSize': pageSize,
            },
          ),
          (json) => CaseMapper.fromJson(json, strings: _strings),
        );
        last = page.items;
      } on ApiException catch (error) {
        // Keep showing the last good list rather than blanking the map.
        debugPrint('cases poll failed: $error');
      }
      yield last;
      await Future<void>.delayed(pollInterval);
    }
  }

  @override
  Future<Case> addCase(Case newCase, {List<String> probeIds = const []}) async {
    final localPhotos = newCase.photos.where((p) => !_isUrl(p)).toList();
    if (localPhotos.isNotEmpty) {
      // The API only stores absolute URLs: a local file must go through
      // POST /uploads/probe + Cloudinary first (not wired yet).
      throw ApiException(
        status: 400,
        code: 'PHOTO_UPLOAD_REQUIRED',
        message: _strings['error.code.PHOTO_UPLOAD_REQUIRED'],
      );
    }

    final json = await _client.postJson(
      '/cases',
      body: {
        ..._createBody(newCase),
        if (probeIds.isNotEmpty) 'probeIds': probeIds,
      },
    );
    return CaseMapper.fromJson(json, strings: _strings);
  }

  @override
  Future<Case> offerHelp({
    required String caseId,
    required HelpType helpType,
  }) async {
    final json = await _client.postJson(
      '/cases/$caseId/help',
      body: {'helpType': helpType.name},
    );
    return CaseMapper.fromJson(json, strings: _strings);
  }

  /// The wire shape of `POST /cases` (`CreateCaseDto`). The server recomputes
  /// `ai`, `trust`, `moderation` and the timestamps; sending them would be
  /// stripped by the whitelist pipe.
  Map<String, dynamic> _createBody(Case c) => {
    'title': c.title,
    'species': c.species.name,
    'category': c.category.name,
    'count': c.count,
    'triage': c.triage.name,
    'lang': _strings.locale.code,
    'location': {
      'lat': c.location.lat,
      'lng': c.location.lng,
      if (c.location.address != null) 'address': c.location.address,
    },
    'description': c.description,
    'conditionTags': c.conditionTags,
    'photos': c.photos,
    if (c.reporterOnSite != null) 'reporterOnSite': c.reporterOnSite,
    if (c.answers != null)
      'answers': {for (final e in c.answers!.entries) e.key.name: e.value},
    if (c.emergencyZoneId != null) 'emergencyZoneId': c.emergencyZoneId,
  };

  static bool _isUrl(String value) =>
      value.startsWith('http://') || value.startsWith('https://');
}
