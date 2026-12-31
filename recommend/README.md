# MoodDrive 服务端

从仓库根目录运行 `python recommend/server.py`。安装与 API 见[主说明](../README.md)。

- `server.py` 使用 Flask 和 Waitress 提供接口及本地媒体分段读取。
- `recommend.py` 载入曲库，读取媒体标签，完成多关键词过滤与情感排序。
- `vision.py` 负责照片校验、人脸检测与模型推理。
- `web/` 是内置网页播放器，无需构建工具。
- `data/demo/` 存放原创试听 MP3，`data/library/` 供用户添加本地音乐。

## HTTP 接口

默认地址为 `http://127.0.0.1:8080`。列表接口在 `messages.data` 中返回本次耗时 `time`（毫秒）、本次结果数 `totals` 和数组 `list`。播放器应检查 `playable` 后再请求 `url`，曲目时长 `duration` 以毫秒计。

| 请求 | 参数与行为 |
| --- | --- |
| GET /api/health | 曲库数量、可播放数量、歌单版本和模型依赖状态 |
| GET /api/catalog.json | 返回全部曲目资料 |
| GET /api/search.json | `keyword` 或 `text` 搜索曲名、歌手和专辑，最长 100 字符。可选 `playable=1`、`mood=0..3` 和 `limit=1..500`，默认 20 条 |
| GET /api/playlist.json | 必填 `mood=0..3`。可用 `current` 指定正在播放的曲目 ID，最多返回 50 首 MP3 |
| POST /api/camera.json | JSON 字段 `data` 为不带前缀的 Base64 图片，可选 `current`。返回 `faces`、`mood` 与歌单。未检测到人脸时返回空列表且不含 `mood` |
| POST /api/emotion_recognition | multipart 表单字段 `image`。成功时顶层 `data` 包含各人脸的 `emotion` 与 `confidence`，无人脸时返回 422 |
| GET /api/log.json | 兼容 Flutter 的播放进度上报，参数为 `uid`、`id`、`idx` 和 0 到 1 的 `time`。默认不落盘 |

在本机使用已授权照片测试上传接口。Windows PowerShell 可将下面的 `curl` 换成 `curl.exe`。

```bash
curl -F "image=@./recommend/test.jpg" http://127.0.0.1:8080/api/emotion_recognition
```
