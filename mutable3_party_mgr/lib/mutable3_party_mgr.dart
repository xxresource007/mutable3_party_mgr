import 'dart:io';

import 'package:adjust_sdk/adjust.dart';
import 'package:adjust_sdk/adjust_config.dart';
import 'package:adjust_sdk/adjust_event.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:firebase_core/firebase_core.dart'
    show FirebaseOptions, Firebase;
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/services.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';

class Mutable3PartyMgr {
  static Mutable3PartyMgr? _instance;
  static Mutable3PartyMgr get instance => _instance ??= Mutable3PartyMgr._();
  Mutable3PartyMgr._();

  static bool _isInitialized = false;
  static FirebaseRemoteConfig? _remoteConfig;

  static Future<void> requestATT() async {
    try {
      // 1. 检查当前状态
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      print("当前 ATT 状态: $status");

      // 2. 只在未确定或拒绝时请求
      if (status == TrackingStatus.notDetermined) {
        // 延迟500ms，避免启动白屏时立刻弹出
        await Future.delayed(const Duration(milliseconds: 500));

        final result =
            await AppTrackingTransparency.requestTrackingAuthorization();
        print("ATT 请求结果: $result");

        // 再次检查最终状态
        final finalStatus =
            await AppTrackingTransparency.trackingAuthorizationStatus;
        await _handleFinalStatus(finalStatus);
      } else if (status == TrackingStatus.denied) {
        print("用户已拒绝追踪，无法再次请求");
        // 可以引导用户去设置中开启
        _showDeniedDialog();
      } else if (status == TrackingStatus.authorized) {
        print("已授权，直接获取 IDFA");
        await _handleFinalStatus(status);
      }
    } catch (e) {
      print("ATT 请求出错: $e");
    }
  }

  static Future<void> _handleFinalStatus(TrackingStatus status) async {
    if (status == TrackingStatus.authorized) {
      try {
        final idfa = await AppTrackingTransparency.getAdvertisingIdentifier();
        print("✅ 获取到 IDFA: $idfa");
        // await MyCache.setString(MyCache.key_IOSIdfa, idfa);
      } catch (e) {
        print("❌ 获取 IDFA 出错: $e");
      }
    } else {
      print("❌ 未授权，无法获取 IDFA");
    }
  }

  static void _showDeniedDialog() {
    // 可选：引导用户去设置开启
    print("需要开启广告追踪才能获得更好的体验");
  }

  /// ✅ 初始化所有 SDK（Firebase + RemoteConfig + Adjust + AppsFlyer）
  static Future<void> init({
    // Adjust
    required String adjustAppToken,

    // AppsFlyer
    required String appsFlyerDevKey,
    required String appsFlyerAppId,

    // Firebase 配置
    required String firebaseApiKey,
    required String firebaseAppId,
    required String firebaseProjectId,
    required String firebaseMessagingSenderId,
    required String firebaseStorageBucket,
    String? firebaseAuthDomain,
    String? firebaseIosBundleId,

    // 环境
    bool production = false,
  }) async {
    // if (_isInitialized) {
    //   print('🔥 Mutable3PartyMgr: 已初始化，跳过');
    //   return;
    // }

    try {
      print('🔥 Mutable3PartyMgr: 开始初始化...');

      // 1️⃣ 初始化 Firebase
      final firebaseOptions = FirebaseOptions(
        apiKey: firebaseApiKey,
        appId: firebaseAppId,
        messagingSenderId: firebaseMessagingSenderId,
        projectId: firebaseProjectId,
        storageBucket: firebaseStorageBucket,
        authDomain: firebaseAuthDomain,
        iosBundleId: firebaseIosBundleId,
      );
      await Firebase.initializeApp(options: firebaseOptions);
      print('✅ Firebase 初始化成功');

      // 2️⃣ 初始化 RemoteConfig
      _remoteConfig = FirebaseRemoteConfig.instance;
      await _remoteConfig!.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: Duration.zero,
        ),
      );
      await _remoteConfig!.fetchAndActivate();
      print('✅ Firebase RemoteConfig 初始化成功');

      // 打印 RemoteConfig 内容
      final remoteUrl = _remoteConfig!.getString('SlotsMIniGame_remoteurl');
      print("🌐 RemoteConfig remoteurl = $remoteUrl");

      final adjustStartEvent = _remoteConfig!.getString(
        'SlotsMIniGame_adjustStartEvent',
      );
      final apfStartEvent = _remoteConfig!.getString(
        'SlotsMIniGame_apfStartEvent',
      );
      print(
        "🎯 adjustStartEvent = $adjustStartEvent, apfStartEvent = $apfStartEvent",
      );

      // 3️⃣ 初始化 Adjust
      final adjustConfig = AdjustConfig(
        adjustAppToken,
        production ? AdjustEnvironment.production : AdjustEnvironment.sandbox,
      );
      Adjust.initSdk(adjustConfig);
      print('✅ Adjust 初始化成功');

      // 4️⃣ 初始化 AppsFlyer
      final appsFlyerOptions = AppsFlyerOptions(
        afDevKey: appsFlyerDevKey,
        appId: appsFlyerAppId,
        showDebug: !production,
        timeToWaitForATTUserAuthorization: 60,
        manualStart: true,
      );

      final appsflyerSdk = AppsflyerSdk(appsFlyerOptions);
      await appsflyerSdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
      print('✅ AppsFlyer 初始化成功');

      _isInitialized = true;
      print('🎉 Mutable3PartyMgr: 所有服务初始化完成！');
    } on PlatformException catch (e) {
      print("❌ Firebase RemoteConfig PlatformException: $e");
      _isInitialized = false;
    } catch (e, stack) {
      print("❌ Mutable3PartyMgr 初始化失败: $e");
      print(stack.toString());
      _isInitialized = false;
    }
  }

  /// ✅ 获取 RemoteConfig 中的远程地址
  static String? getRemoteUrl() {
    try {
      final url = _remoteConfig?.getString('SlotsMIniGame_remoteurl') ?? '';
      print("📡 RemoteConfig URL: $url");
      return url;
    } catch (e) {
      print("⚠️ 获取 RemoteConfig URL 失败: $e");
      return null;
    }
  }

  /// ✅ 获取事件码（Adjust / AppsFlyer）
  static Map<String, String> getEventCodes() {
    try {
      final adjustStartEvent =
          _remoteConfig?.getString('SlotsMIniGame_adjustStartEvent') ?? '';
      final apfStartEvent =
          _remoteConfig?.getString('SlotsMIniGame_apfStartEvent') ?? '';
      print(
        "🎯 RemoteConfig EventCodes: adjust=$adjustStartEvent, apf=$apfStartEvent",
      );
      return {'adjust': adjustStartEvent, 'apf': apfStartEvent};
    } catch (e) {
      print("⚠️ getEventCodes error: $e");
      return {'adjust': '', 'apf': ''};
    }
  }

  /// ✅ 统一事件上报
  static Future<void> trackEvent(
    String eventName, [
    Map<String, dynamic>? params,
  ]) async {
    if (!_isInitialized) {
      print('⚠️ Mutable3PartyMgr: 未初始化，请先调用 init()');
      return;
    }

    try {
      print('📊 跟踪事件: $eventName');

      // Adjust
      final adjustEvent = AdjustEvent(eventName);
      params?.forEach(
        (key, value) => adjustEvent.addPartnerParameter(key, value.toString()),
      );
      Adjust.trackEvent(adjustEvent);
      print('✅ Adjust 上报: $eventName');

      // AppsFlyer
      final appsflyerSdk = AppsflyerSdk(
        AppsFlyerOptions(afDevKey: '', appId: ''),
      );
      await appsflyerSdk.logEvent(eventName, params ?? {});
      print('✅ AppsFlyer 上报: $eventName');
    } catch (e) {
      print('❌ trackEvent error: $e');
    }
  }

  static bool get isInitialized => _isInitialized;

  static void reset() {
    _isInitialized = false;
    _instance = null;
    _remoteConfig = null;
    print('🔄 Mutable3PartyMgr 已重置');
  }
}
