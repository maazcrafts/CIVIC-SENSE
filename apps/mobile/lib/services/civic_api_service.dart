import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/complaint_models.dart';
import '../models/report_draft.dart';

class CivicApiException implements Exception {
  const CivicApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override String toString() => message;
}
abstract class CivicComplaintApi { Future<ComplaintItem> submitComplaint(ReportDraft draft); }

class HttpCivicComplaintApi implements CivicComplaintApi {
  HttpCivicComplaintApi({http.Client? client}) : _client = client;
  final http.Client? _client;
  static const String _baseUrl = String.fromEnvironment('API_BASE_URL');

  @override
  Future<ComplaintItem> submitComplaint(ReportDraft draft) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null || session.accessToken.isEmpty) {
      throw const CivicApiException('Your session has expired. Please log in again.', statusCode: 401);
    }
    if (_baseUrl.trim().isEmpty) throw const CivicApiException('The API address is not configured. Set API_BASE_URL and restart the app.');
    if (draft.location == null || draft.category == null) {
      throw const CivicApiException('Select an issue category and confirm its location before submitting.');
    }
    final base = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final request = http.MultipartRequest('POST', Uri.parse('$base/api/v1/complaints'));
    request.headers['Authorization'] = 'Bearer ' + session.accessToken;
    request.headers['Accept'] = 'application/json';
    request.fields.addAll({
      'title': draft.title.trim(),
      'description': draft.description.trim(),
      'category': draft.category!,
      'priority': draft.priority.name,
      'address': draft.location!.address,
      'latitude': draft.location!.latitude.toString(),
      'longitude': draft.location!.longitude.toString(),
      if ((draft.location!.landmark ?? '').trim().isNotEmpty) 'landmark': draft.location!.landmark!.trim(),
    });
    if (draft.photo != null) {
      final photo = draft.photo!;
      final bytes = photo.bytes ?? await _readPhoto(photo.path);
      if (bytes == null || bytes.isEmpty) throw const CivicApiException('The selected photograph could not be read. Please choose it again.');
      final fileName = photo.name.toLowerCase();
      final mediaType = fileName.endsWith('.png')
          ? MediaType('image', 'png')
          : fileName.endsWith('.webp')
              ? MediaType('image', 'webp')
              : MediaType('image', 'jpeg');
      request.files.add(http.MultipartFile.fromBytes(
        'photo', bytes, filename: photo.name, contentType: mediaType,
      ));
    }
    final client = _client ?? http.Client();
    try {
      final streamed = await client.send(request).timeout(const Duration(seconds: 35));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 201) throw CivicApiException(_readError(response), statusCode: response.statusCode);
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const CivicApiException('The server returned an invalid complaint response.');
      return _complaintFromJson(decoded, draft);
    } on CivicApiException { rethrow; }
    on FormatException { throw const CivicApiException('The server response could not be read. Please retry.'); }
    on SocketException { throw const CivicApiException('Cannot reach CivicConnect. Check your internet connection and API server.'); }
    on HttpException { throw const CivicApiException('The complaint upload could not be completed. Please retry.'); }
    catch (error) {
      debugPrint('Civic complaint submission failed: ' + error.runtimeType.toString());
      throw const CivicApiException('Unable to submit your complaint right now. Please retry.');
    } finally { if (_client == null) client.close(); }
  }

  Future<List<int>?> _readPhoto(String path) async {
    try { final file = File(path); if (await file.exists()) return await file.readAsBytes(); }
    on FileSystemException { return null; }
    return null;
  }
  String _readError(http.Response response) {
    if (response.statusCode == 401) return 'Your session is no longer valid. Please log in again.';
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final error = body['error'];
        if (error is Map && error['message'] is String) return error['message'] as String;
        if (body['detail'] is String) return body['detail'] as String;
      }
    } catch (_) {}
    if (response.statusCode >= 500) return 'CivicConnect is temporarily unavailable. Your report has not been submitted.';
    return 'The complaint could not be submitted. Check the report details and try again.';
  }
  ComplaintItem _complaintFromJson(Map<String, dynamic> json, ReportDraft draft) {
    final status = switch (json['status']) {
      'under_review' => ComplaintStatus.underReview,
      'assigned' => ComplaintStatus.assigned,
      'in_progress' => ComplaintStatus.inProgress,
      'resolved' => ComplaintStatus.resolved,
      'rejected' => ComplaintStatus.rejected,
      'reopened' => ComplaintStatus.reopened,
      _ => ComplaintStatus.submitted,
    };
    final priority = switch (json['priority']) {
      'low' => IssuePriority.low,
      'high' => IssuePriority.high,
      'critical' => IssuePriority.critical,
      _ => IssuePriority.medium,
    };
    final createdAt = DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final date = createdAt.day.toString().padLeft(2, '0') + ' ' + months[createdAt.month - 1] + ' ' + createdAt.year.toString();
    return ComplaintItem(
      id: json['tracking_code']?.toString() ?? '',
      title: json['title']?.toString() ?? draft.title,
      date: date,
      category: json['category']?.toString() ?? draft.category!,
      status: status,
      location: json['address']?.toString() ?? draft.location!.address,
      description: json['description']?.toString() ?? draft.description,
      priority: priority,
      department: json['department']?.toString(),
      photoBytes: draft.photo?.bytes,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}
class CivicApiService {
  CivicApiService._();
  static CivicComplaintApi instance = HttpCivicComplaintApi();
  @visibleForTesting static void resetForTesting() => instance = HttpCivicComplaintApi();
}
