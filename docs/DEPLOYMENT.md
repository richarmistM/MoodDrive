# MoodDrive 部署指南

[返回项目主页](../README.md) · [接口说明](../recommend/README.md) · [Flutter 前端](../ui/README.md)

只有 Python 后端必须运行。它同时提供内置网页、模型推理和音乐文件。Flutter 是可选的独立前端。GitHub Pages 只能托管静态文件，不能直接运行此后端。

## 选择运行方式

| 场景 | 安装内容 | 可用功能 |
| --- | --- | --- |
| 先试听和搜索 | `requirements.txt` | 手动选曲、播放、收藏、搜索 |
| 本机识别 | `requirements-vision.txt` | 基础功能加 OpenCV 和 TensorFlow 推理 |
| 容器部署 | Docker 与 Compose v2 | 镜像内安装完整依赖，音乐目录只读挂载 |

建议使用 64 位 Python 3.12。Windows 上也已用 Python 3.13 验证。完整环境首次安装需要联网下载 TensorFlow 等依赖。推理使用随仓库提供的 `emotion/data/model.keras`，无需额外的模型下载、GPU、API 密钥或 Milvus。

以下命令从项目根目录执行。私有仓库需要账号具有读取权限。已下载源码压缩包的用户可以跳过克隆，解压后进入包含 `Dockerfile` 的目录。

```bash
git clone https://github.com/richarmistM/MoodDrive.git
cd MoodDrive
```

## Windows 本机部署

在 PowerShell 中执行以下命令。如果系统没有 `py` 启动器，可用已安装的 64 位 Python 路径代替 `py -3.12`。

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements-vision.txt
.\.venv\Scripts\python.exe -m pip check
.\start.cmd
```

看到服务地址后保持窗口开启，访问 [播放器](http://127.0.0.1:8080/)。以后可以直接双击 `start.cmd`。按 Ctrl+C 停止服务。若要改端口，先执行 `$env:PORT = "8090"`，再运行 `.\start.cmd`，随后访问 http://127.0.0.1:8090/ 。

## Linux / macOS 本机部署

确认 `python3.12` 能创建虚拟环境。若 Linux 发行版单独提供 venv 模块，请安装与 Python 版本匹配的 venv 包。

```bash
python3.12 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements-vision.txt
.venv/bin/python -m pip check
.venv/bin/python recommend/server.py
```

只在当前进程修改端口时，使用 `PORT=8090 .venv/bin/python recommend/server.py`。终端按 Ctrl+C 停止服务。

## Docker Compose

在 Docker 引擎已启动时执行以下命令。第一次构建会下载 Python 镜像及依赖。

```bash
docker compose config
docker compose up -d --build
docker compose ps
docker compose logs --tail=80 mooddrive
```

访问 http://127.0.0.1:8080/ 。容器内部监听 8080，宿主机只向回环地址发布端口。需要换端口时，在项目根目录的 `.env` 文件中写入 `MOODDRIVE_PORT=8090`，再执行 `docker compose up -d`。容器内进程使用 UID 10001，需要有权读取挂载目录和其中的音频。

| 操作 | 命令 |
| --- | --- |
| 重新扫描挂载的曲库 | `docker compose restart mooddrive` |
| 查看实时日志 | `docker compose logs -f mooddrive` |
| 更新代码或依赖后重新构建 | `docker compose up -d --build` |
| 停止并移除容器，保留宿主机曲库 | `docker compose down` |

容器只打包演示音乐、歌曲资料、模型和应用代码。个人媒体通过 `./recommend/data/library` 只读挂载。不要在镜像内直接修改曲库。原生 Python 服务与 Docker 不能同时占用同一宿主机端口。

## 添加自己的音乐

新建 `recommend/data/library/`，将文件直接放在这一层。服务启动时扫描曲库，添加或改名后重启服务。

```text
recommend/data/library/
├── [0] 歌手 - 动感曲目.mp3
├── [1] 歌手 - 抒情曲目.mp3
├── [2] 歌手 - 个性曲目.mp3
├── [3] 歌手 - 舒缓曲目.mp3
└── 演示视频.mp4
```

- 标题、歌手和专辑优先读取媒体内部标签。没有风格前缀的 MP3 也能手动播放。
- 关联现有资料时，使用 `music_tag.csv` 中的 ID 作为文件名，例如 `<ID>.mp3`。系统会沿用 CSV 中的情感标签。可在网页“全部曲目”中将鼠标移到未关联条目的左侧图标查看 ID。
- 自动推荐只使用 MP3。若同标签和相近标签都没有可用音频，则从其他可播放 MP3 中选取。没有 MP3 时不会用视频冒充歌曲。
- 个人曲库和播放日志由 `.gitignore` 排除。原生运行还会读取已有的 `recommend/data/audio.mp3` 和 `video.mp4`，这两个本地可选文件不在 GitHub 仓库或容器内。

## 配置与隐私

| 参数 | 默认值 | 作用 |
| --- | --- | --- |
| `HOST` | `127.0.0.1` | 原生 Python 服务监听地址 |
| `PORT` | `8080` | 原生 Python 服务端口 |
| `MOODDRIVE_PORT` | `8080` | Compose 发布到宿主机的端口 |
| `MOODDRIVE_LOG` | 关闭 | 原生服务设为 `1` 后，合法日志请求会写入 `recommend/data/playback.csv` |
| `TEST_VISION` | 关闭 | 设为 `1` 后启用模型测试 |

Python 入口直接读取进程环境变量，不会自动加载 Compose 的 `.env`。默认容器没有为播放日志配置可写卷。Flutter 的播放上报还需显式启用 `playback_logging`，见 [Flutter 说明](../ui/README.md)。

本项目没有内置用户认证。保持默认的回环地址即可在本机使用。跨设备使用时，应置于有访问控制和 HTTPS 的反向代理后，限制请求体大小并禁用请求体日志。浏览器摄像头通常要求本机地址或 HTTPS。远程识别会把照片发送到后端，请先确认使用者授权。浏览器跨域开发默认允许本机 3000 端口。

## 验证与排错

在服务运行时另开终端。Windows 可使用 `Invoke-RestMethod http://127.0.0.1:8080/api/health`，其他平台可以使用以下命令。

```bash
curl -fsS http://127.0.0.1:8080/api/health
curl -fsS "http://127.0.0.1:8080/api/playlist.json?mood=1"
```

完整安装且未添加个人音乐时，应看到 `tracks=406`、`playable=3`、`playlistVersion=1` 和 `visionInstalled=true`。最后一个字段只检查模型和依赖是否存在。要验证真实推理，运行下面的测试，或在网页上传一张有权使用的正面照片。

**Windows PowerShell**

```powershell
$env:TEST_VISION = "1"
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

**Linux / macOS**

```bash
TEST_VISION=1 .venv/bin/python -m unittest discover -s tests -v
```

模型测试模拟人脸位置并加载实际权重。若要验证从照片到分类的完整流程，另将自备的正面照片保存为 `recommend/test.jpg`。缺少该文件时只跳过照片测试。基础环境运行测试时不要设置 `TEST_VISION`。

| 现象 | 处理方法 |
| --- | --- |
| 端口占用或仍提示旧版 | 先停止旧窗口或容器，确认端口，再启动并强制刷新页面 |
| 摄像头不可用 | 确认浏览器权限和安全上下文，也可以直接选择照片 |
| 识别接口返回 503 | 确认启动时使用同一个虚拟环境，安装完整依赖并检查模型路径 |
| 识别接口返回 400、413 或 422 | 使用 JPEG、PNG 或 WebP 正面照片。网页限制 4.5 MB，图像不超过 800 万像素。422 表示上传接口没有检测到人脸 |
| 有推荐但没有声音 | 确认有可播放的 MP3，点击播放以解除浏览器自动播放限制 |
| 风格不同但歌曲相同 | 为缺少的标签添加本地 MP3，尤其是 `[2]`，然后重启 |
| Docker 看不到新增文件 | 检查宿主机挂载路径、文件读权限和目录层级，再重启容器 |

更新前保留个人曲库和本地配置。使用 Git 安装时先执行 `git status` 检查本地修改，再执行 `git pull --ff-only`。原生部署重新安装依赖并重启，Docker 部署重新构建。
