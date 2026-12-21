import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/gpn/service/gpn_profile_import.dart';
import 'package:hiddify/features/gpn/ui/services/device_id_store.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Импорт подписки GPN в профили Hiddify и connect/disconnect через ядро.
class GpnVpnBridge {
  GpnVpnBridge._();

  static Future<String?> importSubscription(WidgetRef ref, String url, {String? deviceId}) async {
    final id = (deviceId != null && deviceId.trim().isNotEmpty)
        ? deviceId.trim()
        : await DeviceIdStore().getOrCreate();
    final trimmed = withDeviceId(url.trim(), id);
    return gpnImportSubscriptionProfile(ref, trimmed);
  }

  /// Пробрасывает device_id в /subp для учёта слота устройства.
  static String withDeviceId(String url, String? deviceId) {
    final id = deviceId?.trim() ?? '';
    if (id.isEmpty || !url.contains('/subp/')) return url;
    final uri = Uri.parse(url);
    if (uri.queryParameters.containsKey('did')) return url;
    return uri.replace(queryParameters: {...uri.queryParameters, 'did': id}).toString();
  }

  static Future<void> connect(WidgetRef ref) async {
    await ref.read(Preferences.startedByUser.notifier).update(true);
    final conn = ref.read(connectionNotifierProvider);
    if (conn case AsyncData(:final value) when value.isDisconnected) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }

  static Future<void> disconnect(WidgetRef ref) async {
    await ref.read(Preferences.startedByUser.notifier).update(false);
    final conn = ref.read(connectionNotifierProvider);
    if (conn case AsyncData(:final value) when value.isConnected) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }

  static bool isConnected(WidgetRef ref) {
    final conn = ref.watch(connectionNotifierProvider);
    return conn.when(
      data: (s) => s.isConnected,
      loading: () => false,
      error: (_, _) => false,
    );
  }

  static bool isSwitching(WidgetRef ref) {
    final conn = ref.watch(connectionNotifierProvider);
    return conn.when(
      data: (s) => s.isSwitching,
      loading: () => true,
      error: (_, _) => false,
    );
  }

  static String? connectionError(WidgetRef ref) {
    final conn = ref.watch(connectionNotifierProvider);
    if (conn case AsyncData(:final value)) {
      if (value case Disconnected(:final connectionFailure?)) {
        return connectionFailure.toString();
      }
    }
    return null;
  }
}
