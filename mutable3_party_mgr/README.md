# mutable3_party_mgr

一个统一的第三方管理器，封装了以下能力：
- Firebase 初始化与 Remote Config 拉取
- Adjust 初始化与事件上报
- AppsFlyer 初始化与事件上报
- iOS App Tracking Transparency (ATT) 授权与 IDFA 读取

适用于 Flutter 应用快速集成上述服务。

## 安装

在你的主工程的 `pubspec.yaml` 中加入（本地 path 依赖）：

```yaml
dependencies:
  mutable3_party_mgr:
    path: packages/mutable3_party_mgr
```

或发布到 pub.dev 后，直接：

```yaml
dependencies:
  mutable3_party_mgr: ^0.1.0
```

## 使用

```dart
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:mutable3_party_mgr/mutable3_party_mgr.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isIOS) {
    await Mutable3PartyMgr.requestATT();
  }

  await Mutable3PartyMgr.init(
    // Adjust
    adjustAppToken: 'YOUR_ADJUST_APP_TOKEN',

    // AppsFlyer
    appsFlyerDevKey: 'YOUR_APPSFLYER_DEV_KEY',
    appsFlyerAppId: 'YOUR_IOS_APP_ID',

    // Firebase
    firebaseApiKey: 'YOUR_FIREBASE_API_KEY',
    firebaseAppId: 'YOUR_FIREBASE_APP_ID',
    firebaseProjectId: 'YOUR_FIREBASE_PROJECT_ID',
    firebaseMessagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    firebaseStorageBucket: 'YOUR_STORAGE_BUCKET',
    firebaseAuthDomain: 'YOUR_AUTH_DOMAIN', // 可选
    firebaseIosBundleId: 'YOUR_IOS_BUNDLE_ID', // 可选

    production: false, // 生产环境请设为 true
  );

  // Remote Config 读取
  final remoteUrl = Mutable3PartyMgr.getRemoteUrl();

  // 事件上报
  await Mutable3PartyMgr.trackEvent('app_start', {'source': 'example'});
}
```

## iOS 配置注意事项

- App Tracking Transparency 需要在 `Info.plist` 添加 `NSUserTrackingUsageDescription`
- 如需获取 IDFA，需在 Xcode 的目标 -> Signing & Capabilities 启用相关广告标识配置
- AppsFlyer 与 Adjust 需要完成 SDK 官方文档的 iOS 配置步骤（例如 URL Schemes、SKAdNetwork、权限声明等）
- Firebase Remote Config 依赖 `firebase_core` 与 `firebase_remote_config`，确保在 iOS 工程正确集成 Firebase（GoogleService-Info.plist 或使用 `FirebaseOptions` 动态初始化）

## API

- `Mutable3PartyMgr.requestATT()`: 请求 iOS 追踪授权并（如授权）读取 IDFA
- `Mutable3PartyMgr.init({...})`: 初始化 Firebase、Remote Config、Adjust、AppsFlyer
- `Mutable3PartyMgr.getRemoteUrl()`: 读取 Remote Config 中 `SlotsMIniGame_remoteurl`
- `Mutable3PartyMgr.getEventCodes()`: 读取 `SlotsMIniGame_adjustStartEvent` 与 `SlotsMIniGame_apfStartEvent`
- `Mutable3PartyMgr.trackEvent(eventName, [params])`: 同时上报 Adjust 与 AppsFlyer 事件
- `Mutable3PartyMgr.reset()`: 重置内部状态（测试用）

## 版本

详见 `CHANGELOG.md`

## 许可

MIT，见 `LICENSE`