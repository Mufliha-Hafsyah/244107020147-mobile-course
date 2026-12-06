import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Membangun instance Dio dengan validasi TLS ketat.
/// Jika [pinnedCaBytes] disediakan (untuk domain yang dikelola sendiri),
/// hanya sertifikat/CA tersebut yang dipercaya.
Dio buildSecureDio({
  required String baseUrl,
  List<int>? pinnedCaBytes,
}) {
  final context = pinnedCaBytes != null
      ? (SecurityContext(withTrustedRoots: false)
          ..setTrustedCertificatesBytes(pinnedCaBytes))
      : SecurityContext.defaultContext;

  return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    )
    ..httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(context: context);
        // Selalu tolak sertifikat yang gagal validasi TLS.
        client.badCertificateCallback = (_, _, _) => false;
        return client;
      },
    );
}