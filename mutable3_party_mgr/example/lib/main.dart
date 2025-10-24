import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mutable3_party_mgr/mutable3_party_mgr.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isIOS) {
    await Mutable3PartyMgr.requestATT();
  }

  await Mutable3PartyMgr.init(
    adjustAppToken: 'YOUR_ADJUST_APP_TOKEN',
    appsFlyerDevKey: 'YOUR_APPSFLYER_DEV_KEY',
    appsFlyerAppId: 'YOUR_IOS_APP_ID',
    firebaseApiKey: 'YOUR_FIREBASE_API_KEY',
    firebaseAppId: 'YOUR_FIREBASE_APP_ID',
    firebaseProjectId: 'YOUR_FIREBASE_PROJECT_ID',
    firebaseMessagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    firebaseStorageBucket: 'YOUR_STORAGE_BUCKET',
    firebaseAuthDomain: 'YOUR_AUTH_DOMAIN',
    firebaseIosBundleId: 'YOUR_IOS_BUNDLE_ID',
    production: false,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('mutable3_party_mgr example')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () async {
                  await Mutable3PartyMgr.trackEvent(
                      'app_start', {'source': 'example_button'});
                },
                child: const Text('Track Event'),
              ),
              ElevatedButton(
                onPressed: () {
                  final url = Mutable3PartyMgr.getRemoteUrl();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Remote URL: ${url ?? "null"}')),
                  );
                },
                child: const Text('Get Remote URL'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
