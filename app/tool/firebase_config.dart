// Builds config/firebase.<env>.json (git-ignored) from the files Firebase gives you
// when you register the apps. Those downloaded files are never committed either.
//
//   dart run tool/firebase_config.dart --env dev \
//       --android path/to/google-services.json \
//       [--ios path/to/GoogleService-Info.plist]
//
// The Android app is picked by package name: <APPLICATION_ID from brand.json> + ".dev" for dev.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final opts = _parse(args);
  final env = opts['env'] ?? 'dev';
  final brandId = opts['brand'] ?? 'yaksha';
  final androidPath = opts['android'];
  final iosPath = opts['ios'];
  if (androidPath == null && iosPath == null) {
    _fail('Give --android <google-services.json> and/or --ios <GoogleService-Info.plist>.');
  }

  final brand = jsonDecode(File('brand/$brandId/brand.json').readAsStringSync()) as Map<String, dynamic>;
  final baseId = brand['APPLICATION_ID'] as String;
  final appId = env == 'prod' ? baseId : '$baseId.$env';

  final outFile = File('config/firebase.$env.json');
  final out = outFile.existsSync()
      ? (jsonDecode(outFile.readAsStringSync()) as Map<String, dynamic>)
      : <String, dynamic>{};

  if (androidPath != null) {
    final gs = jsonDecode(File(androidPath).readAsStringSync()) as Map<String, dynamic>;
    final info = gs['project_info'] as Map<String, dynamic>;
    final clients = (gs['client'] as List).cast<Map<String, dynamic>>();
    final client = clients.firstWhere(
      (c) => (c['client_info']['android_client_info']['package_name'] as String) == appId,
      orElse: () => _fail('No Android app "$appId" in $androidPath. Register it in Firebase first.'),
    );
    out['FIREBASE_PROJECT_ID'] = info['project_id'];
    out['FIREBASE_MESSAGING_SENDER_ID'] = info['project_number'];
    out['FIREBASE_ANDROID_APP_ID'] = client['client_info']['mobilesdk_app_id'];
    out['FIREBASE_ANDROID_API_KEY'] = (client['api_key'] as List).first['current_key'];
  }

  if (iosPath != null) {
    final plist = File(iosPath).readAsStringSync();
    String key(String k) {
      final m = RegExp('<key>$k</key>\\s*<string>([^<]*)</string>').firstMatch(plist);
      if (m == null) _fail('$k not found in $iosPath');
      return m.group(1)!;
    }

    if (key('BUNDLE_ID') != appId) _fail('$iosPath is for ${key('BUNDLE_ID')}, expected $appId.');
    out['FIREBASE_PROJECT_ID'] = key('PROJECT_ID');
    out['FIREBASE_MESSAGING_SENDER_ID'] = key('GCM_SENDER_ID');
    out['FIREBASE_IOS_APP_ID'] = key('GOOGLE_APP_ID');
    out['FIREBASE_IOS_API_KEY'] = key('API_KEY');
    out['FIREBASE_IOS_BUNDLE_ID'] = appId;
  }

  outFile.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');
  stdout.writeln('Wrote ${outFile.path} for $appId (project ${out['FIREBASE_PROJECT_ID']}).');
}

Map<String, String> _parse(List<String> args) {
  final m = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    if (args[i].startsWith('--') && i + 1 < args.length) m[args[i].substring(2)] = args[++i];
  }
  return m;
}

Never _fail(String msg) {
  stderr.writeln('error: $msg');
  exit(1);
}
