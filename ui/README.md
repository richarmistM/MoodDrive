# MoodDrive Flutter

先从项目根目录启动 [MoodDrive 服务](../README.md)，然后在本目录使用 Flutter 3.29.3 执行以下命令。

```powershell
flutter pub get
flutter run -d web-server --web-port=3000 --dart-define-from-file=env.json
flutter build web --release --no-web-resources-cdn --dart-define-from-file=env.json
```

开发页面使用 http://localhost:3000 。修改 `env.json` 中的 `server_url` 可以设置后端地址。构建产物在 `build/web/`，独立于内置网页播放器。

车载页面手动开启摄像头后每五秒发送一帧。首次检测到人脸时自动切歌，之后连续两次检测到相同的新风格才切换。关闭摄像头或离开控制器会释放媒体流。播放日志默认关闭，启用需同时设置编译参数 `--dart-define=playback_logging=true` 与后端环境变量 `MOODDRIVE_LOG=1`。
