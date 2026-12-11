# Feiba

Feiba 是参考 [TiebaLite](https://github.com/zzc10086/TiebaLite) 产品形态的 Flutter 版贴吧客户端原型，支持 **Android** 与 **Windows** 双平台。

## 当前状态

- 界面与交互闭环已完整：首页推荐流、吧列表与关注、单吧页、主题页（回帖、点赞、收藏）、搜索、用户主页、我的收藏、发主题帖、设置（深浅色模式、主题色、字号、昵称）。
- 数据层已抽象为 `TiebaRepository` 接口（见 `lib/repositories/tieba_repository.dart`），当前实现是本地种子数据（`SeedTiebaRepository`，启动即可离线体验全部功能）。后续接真实贴吧接口时换一个实现即可，页面代码不需要改动。真实接口还需要签名、Cookie 与 protobuf 协议层，这部分不在当前版本范围内单独处理。
- 状态保存在应用内存中，重启后恢复为种子数据初始状态。

## 运行

需要先安装 Flutter SDK（本仓库开发时使用 Flutter 3.47 / Dart 3.13）。

```bash
flutter pub get

# Windows 桌面
flutter run -d windows

# Android 设备或模拟器
flutter run
```

## 构建

```bash
flutter build apk --debug      # Android APK
flutter build windows --debug # Windows 桌面构建
```

## 目录结构

- `lib/models.dart`：吧、主题帖、回复、用户模型。
- `lib/data/seed_data.dart`：本地演示种子数据（原创虚构内容）。
- `lib/repositories/tieba_repository.dart`：仓库接口与种子数据实现。
- `lib/state/app_state.dart`：应用状态（ChangeNotifier）与 FeibaScope 注入。
- `lib/theme.dart`：Material 3 主题构建（种子色 + 深浅色）。
- `lib/widgets/common.dart`：头像、等级徽章、点赞按钮、主题帖卡片等共用组件。
- `lib/pages/`：首页、吧列表与单吧页、主题页、搜索、发帖、我的、用户主页、收藏、设置。
- `lib/app.dart`：根组件与底部导航外壳；`lib/main.dart` 为入口。
- `test/`：模型单元测试与关键交互的 Widget 测试。

## 说明

本项目仅为学习与界面原型目的，不连接真实贴吧服务器，不包含任何真实账号或帖子数据。种子数据中的吧、用户与帖子均为虚构的演示内容。
