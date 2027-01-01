import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../cloud/supabase_config.dart';

/// A validated public release policy read from app_settings.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.minimumSupportedVersion,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.isMandatory,
  });

  final String latestVersion;
  final String minimumSupportedVersion;
  final String releaseNotes;
  final Uri downloadUrl;
  final bool isMandatory;
}

class AppUpdateService {
  AppUpdateService._();

  static const String settingKey = 'tatlu_update_policy';
  static final RegExp _versionPattern =
      RegExp(r'^\d+\.\d+\.\d+(?:\+\d+)?$');

  /// Returns null when cloud settings are unavailable, unpublished, invalid,
  /// or when the installed app is already current. Network errors are ignored.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    if (!SupabaseConfig.isConfigured) return null;

    try {
      final row = await Supabase.instance.client
          .from('app_settings')
          .select('value,is_public')
          .eq('key', settingKey)
          .eq('is_public', true)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (row == null || row['is_public'] != true) return null;
      final value = row['value'];
      if (value is! Map) return null;

      final package = await PackageInfo.fromPlatform();
      final installed = package.buildNumber.isEmpty
          ? package.version
          : '${package.version}+${package.buildNumber}';
      return parsePolicy(value, installed);
    } catch (_) {
      // Updates must never prevent offline use or normal startup.
      return null;
    }
  }

  /// Validates a release policy and determines whether it applies to [installedVersion].
  /// Kept pure so policy behavior can be unit-tested without a live Supabase project.
  static AppUpdateInfo? parsePolicy(
    Map<dynamic, dynamic> value,
    String installedVersion,
  ) {
    final latest = value['latest_version'];
    final minimum = value['minimum_supported_version'];
    final notes = value['release_notes'];
    final rawUrl = value['download_url'];
    if (latest is! String ||
        minimum is! String ||
        !_versionPattern.hasMatch(latest) ||
        !_versionPattern.hasMatch(minimum) ||
        !_versionPattern.hasMatch(installedVersion) ||
        compareVersions(minimum, latest) > 0 ||
        rawUrl is! String) {
      return null;
    }

    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }

    final latestComparison = compareVersions(latest, installedVersion);
    if (latestComparison <= 0) return null;

    final forcedByMinimum =
        compareVersions(minimum, installedVersion) > 0;
    final forcedByPolicy = value['force_update'] == true;
    return AppUpdateInfo(
      latestVersion: latest,
      minimumSupportedVersion: minimum,
      releaseNotes: notes is String ? notes : '',
      downloadUrl: uri,
      isMandatory: forcedByMinimum || forcedByPolicy,
    );
  }

  /// Compares numeric major.minor.patch, then Flutter build number.
  /// Build suffix is used as a tie-breaker for releases with equal core
  /// versions (e.g. 0.3.1+3 is newer than 0.3.1+2).
  static int compareVersions(String left, String right) {
    final a = _parseVersion(left);
    final b = _parseVersion(right);
    for (var i = 0; i < 3; i++) {
      final comparison = a[i].compareTo(b[i]);
      if (comparison != 0) return comparison;
    }
    return a[3].compareTo(b[3]);
  }

  static List<int> _parseVersion(String version) {
    if (!_versionPattern.hasMatch(version)) {
      throw FormatException('Invalid Tatlu version: $version');
    }
    final parts = version.split('+');
    final core = parts.first.split('.').map(int.parse).toList();
    final build = parts.length == 2 ? int.parse(parts[1]) : 0;
    return [...core, build];
  }
}
);

  /// Returns null when cloud settings are unavailable, unpublished, invalid,
  /// or when the installed app is already current. Network errors are ignored.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    if (!SupabaseConfig.isConfigured) return null;

    try {
      final row = await Supabase.instance.client
          .from('app_settings')
          .select('value,is_public')
          .eq('key', settingKey)
          .eq('is_public', true)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (row == null || row['is_public'] != true) return null;
      final value = row['value'];
      if (value is! Map) return null;

      final package = await PackageInfo.fromPlatform();
      final installed = package.buildNumber.isEmpty
          ? package.version
          : '${package.version}+${package.buildNumber}';
      return parsePolicy(value, installed);
    } catch (_) {
      // Updates must never prevent offline use or normal startup.
      return null;
    }
  }

  /// Validates a release policy and determines whether it applies to [installedVersion].
  /// Kept pure so policy behavior can be unit-tested without a live Supabase project.
  static AppUpdateInfo? parsePolicy(
    Map<dynamic, dynamic> value,
    String installedVersion,
  ) {
    final latest = value['latest_version'];
    final minimum = value['minimum_supported_version'];
    final notes = value['release_notes'];
    final rawUrl = value['download_url'];
    if (latest is! String ||
        minimum is! String ||
        !_versionPattern.hasMatch(latest) ||
        !_versionPattern.hasMatch(minimum) ||
        !_versionPattern.hasMatch(installedVersion) ||
        compareVersions(minimum, latest) > 0 ||
        rawUrl is! String) {
      return null;
    }

    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }

    final latestComparison = compareVersions(latest, installedVersion);
    if (latestComparison <= 0) return null;

    final forcedByMinimum =
        compareVersions(minimum, installedVersion) > 0;
    final forcedByPolicy = value['force_update'] == true;
    return AppUpdateInfo(
      latestVersion: latest,
      minimumSupportedVersion: minimum,
      releaseNotes: notes is String ? notes : '',
      downloadUrl: uri,
      isMandatory: forcedByMinimum || forcedByPolicy,
    );
  }

  /// Compares numeric major.minor.patch, then Flutter build number.
  /// Build suffix is used as a tie-breaker for releases with equal core
  /// versions (e.g. 0.3.1+3 is newer than 0.3.1+2).
  static int compareVersions(String left, String right) {
    final a = _parseVersion(left);
    final b = _parseVersion(right);
    for (var i = 0; i < 3; i++) {
      final comparison = a[i].compareTo(b[i]);
      if (comparison != 0) return comparison;
    }
    return a[3].compareTo(b[3]);
  }

  static List<int> _parseVersion(String version) {
    if (!_versionPattern.hasMatch(version)) {
      throw FormatException('Invalid Tatlu version: $version');
    }
    final parts = version.split('+');
    final core = parts.first.split('.').map(int.parse).toList();
    final build = parts.length == 2 ? int.parse(parts[1]) : 0;
    return [...core, build];
  }
}
