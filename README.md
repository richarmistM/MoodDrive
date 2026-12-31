# MoodDrive

MoodDrive 是一个在本地运行的车载音乐播放器。选一张照片或拍摄一帧画面，播放器会根据面部表情生成可播放的歌单，并尝试切换到第一首歌。也可以关闭摄像头，直接按风格选曲。

[部署指南](docs/DEPLOYMENT.md) · [服务端说明](recommend/README.md) · [Flutter 客户端](ui/README.md) · [许可证](LICENSE)

![MoodDrive 内置网页播放器，左侧为播放控制，右侧为风格选择和曲库](docs/player.png)

## 快速开始

推荐使用 **64 位 Python 3.12**。如果只想先体验播放、搜索和手动换歌，将下面的 `requirements-vision.txt` 换为 `requirements.txt` 即可。内置网页无需安装 Flutter、Node.js 或数据库。

```bash
git clone https://github.com/richarmistM/MoodDrive.git
cd MoodDrive
```

**Windows PowerShell**

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-vision.txt
.\start.cmd
```

**Linux / macOS**

```bash
python3.12 -m venv .venv
.venv/bin/python -m pip install -r requirements-vision.txt
.venv/bin/python recommend/server.py
```

打开 [本地播放器](http://127.0.0.1:8080/)。也可使用 [Docker Compose](docs/DEPLOYMENT.md#docker-compose) 部署。首次识别会加载模型，可能需要几秒钟。

## 试一次自动切歌

1. 在“可播放”中播放《霓虹加速》，确认进度条开始移动。
2. 点击“识别表情”，选择一张已获授权的正面照片，或开启摄像头拍照。网页只提交选中的单帧。
3. 查看识别结果、模型分数和歌单。检测不到人脸时会保留原曲。浏览器限制自动播放时，点击播放按钮即可。
4. 也可以点击“抒情”和“舒缓”对比不同曲目。点击“可播放”可返回本地媒体列表。

仓库包含 **3 首 32 秒原创试听音乐** 和 **403 条歌曲资料**。只有关联了媒体文件的条目才能播放。个人音乐、原项目视频、歌词和测试照片不随仓库分发。

| 模型输出 | 风格 | 文件名前缀 | 仓库默认曲目 |
| --- | --- | --- | --- |
| 开心 | 动感 | `[0]` | 霓虹加速 |
| 悲伤 | 抒情 | `[1]` | 雨停之前 |
| 惊讶 | 个性 | `[2]` | 未添加对应媒体时回退到动感 |
| 平静、害怕、愤怒、厌恶 | 舒缓 | `[3]` | 沿岸微风 |

**为什么两个风格可能听到同一首歌？** 推荐器优先选择同标签 MP3，再补充相近风格。动感与个性互补，抒情与舒缓互补。要让四种风格的首选曲目都不同，请把一首自己的 MP3 命名为 `[2] 歌手 - 歌名.mp3`，放进 `recommend/data/library/` 后重启。自动识别时，如果首选曲目正在播放且还有其他候选，播放器会将它移至队尾。

## 工作原理

- **识别**　[vision.py](recommend/vision.py) 使用 OpenCV 找到人脸，最多处理四张，按面积选取最大的人脸作为推荐依据。Keras 模型使用 64 × 64 灰度图，输出七类表情及模型分数。
- **推荐**　[recommend.py](recommend/recommend.py) 从 CSV 和本地媒体读取曲库，根据 `MOODS` 规则生成最多 50 首的播放列表。视频可以手动播放，不进入自动推荐。
- **播放**　[server.py](recommend/server.py) 使用 Flask 与 Waitress 提供 API、网页和媒体分段读取。收藏保存在浏览器中。Flutter 车载端开启摄像头后每五秒取一帧，首次识别立即生效，之后连续两次得到相同的新风格才切歌。

表情分类只是选曲参考，不能确定人的真实心情。请在停车时操作。默认服务仅监听本机，识别图像在内存中处理，播放日志默认关闭。若连接远程服务，图像会发送到该服务。网络部署注意事项见[部署指南](docs/DEPLOYMENT.md)。

## 开发与验证

在已安装依赖的 Python 环境中运行 `python -m unittest discover -s tests -v`。设置 `TEST_VISION=1` 可增加模型推理测试，详见[验证与排错](docs/DEPLOYMENT.md#验证与排错)。

项目代码采用 [木兰宽松许可证第 2 版](LICENSE)。字体许可见 [OFL.txt](ui/google_fonts/OFL.txt)。试听音乐使用 Sound 生成，项目未附带训练集。请仅添加有权使用的媒体。
