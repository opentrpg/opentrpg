import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TrustStore {
  const TrustStore._(this.context, this.certificateCount);

  final SecurityContext context;

  final int certificateCount;

  static const MethodChannel channel = MethodChannel('com.opentrpg/trust');

  static Future<TrustStore> load({@visibleForTesting bool? isAndroid}) async {
    if (!(isAndroid ?? (!kIsWeb && Platform.isAndroid))) return fromPem(const []);
    final system = await _read('systemCertificates');
    return fromPem(await _read('userCertificates'), system: system);
  }

  static Future<List<String>> _read(String method) async {
    try {
      return await channel.invokeListMethod<String>(method) ?? const [];
    } catch (error) {
      debugPrint('Could not read $method: $error');
      return const [];
    }
  }

  @visibleForTesting
  static TrustStore fromPem(List<String> certificates, {List<String> system = const []}) {
    final context = SecurityContext(withTrustedRoots: true);
    for (final pem in system) {
      _trust(context, pem);
    }
    var added = 0;
    for (final pem in certificates) {
      if (_trust(context, pem)) added++;
    }
    return TrustStore._(context, added);
  }

  static bool _trust(SecurityContext context, String pem) {
    try {
      context.setTrustedCertificatesBytes(utf8.encode(pem));
      return true;
    } catch (error) {
      debugPrint('Skipping an invalid certificate: $error');
      return false;
    }
  }
}

class _TrustHttpOverrides extends HttpOverrides {
  _TrustHttpOverrides(this._context);

  final SecurityContext _context;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context ?? _context);
}

Future<TrustStore> installGlobalHttpOverrides({@visibleForTesting bool? isAndroid}) async {
  final store = await TrustStore.load(isAndroid: isAndroid);
  HttpOverrides.global = _TrustHttpOverrides(store.context);
  return store;
}

final trustedUserCertificateCountProvider = Provider<int>((ref) => 0);
