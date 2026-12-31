import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:fullscreen_window/fullscreen_window.dart';
import 'package:get/get.dart';
import 'package:logging/logging.dart';
import 'package:media_kit/media_kit.dart'; // Provides [Player], [Media], [Playlist] etc.
import 'package:media_kit_video/media_kit_video.dart'; // Provides [VideoController] & [Video] etc.
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:widgets_to_image/widgets_to_image.dart';
import 'dart:math' show Random;
import 'dart:async';
import 'dart:convert';

import '../models/item.dart';
import '../services/data.dart';

//当前播放状态
enum PlayerState { loading, ready, paused, playing, finished, error }

enum PlayerLoopMode {
  single, //单曲循环
  list, //列表循环
  shuffle, //随机播放
}

enum PlayerSpeed {
  speed_0_75('0.75x', .75),
  speed_1('1x', 1),
  speed_1_5('1.5x', 1.5),
  speed_2('2x', 2.0);

  final String label; // define a private field
  final double value;
  const PlayerSpeed(this.label, this.value); // constructor
}

/*
 * 控制器
 */
class PlayerController extends GetxController {
  final logger = Logger('PlayerController');
  final GlobalKey<ScaffoldState> scaffoldkey = GlobalKey<ScaffoldState>();
  ScrollController scrollController = ScrollController();
  late final DataService dataService = Get.find<DataService>();

  // Create a [Player] to control playback.
  late final player = Player(
    configuration: PlayerConfiguration(
      ready: () {
        // logger.info('The player initialization is complete.');
        _listenEvent();
        tryPlay();
      },
    ),
  );
  // Create a [VideoController] to handle video output from [Player].
  late final videoController = VideoController(player);

  //整个播放器是否初始化完成
  final inited = false.obs;

  //当前播放列表
  final currentQueue = <MediaItem>[].obs;
  final currentIndex = (-1).obs;

  final current = Duration.zero.obs;
  final buffered = Duration.zero.obs;
  final total = Duration.zero.obs;
  final favor = false.obs;
  final volume = (0.8).obs;
  final time = (0).obs;

  //当前播放状态
  final playerState = PlayerState.loading.obs;
  var ready = false.obs;
  var fullscreen = false.obs;

  var loopMode = PlayerLoopMode.list.obs;
  var speed = PlayerSpeed.speed_1.obs;

  final autoPlay = false.obs;
  final keyword = ''.obs;

  webrtc.MediaStream? _localStream;
  final localRenderer = webrtc.RTCVideoRenderer();
  var cameraReady = false.obs;
  WidgetsToImageController captureController = WidgetsToImageController();
  Timer? _captureTimer;
  bool _capturing = false;
  bool _opening = false;
  int? _activeMood;
  int? _candidateMood;
  int _consecutive = 0;

  @override
  void onInit() async {
    super.onInit();
    await loadPlaylist();
    if (const bool.fromEnvironment('playback_logging')) {
      ever(time, (_) => _sendTrack());
    }
    await localRenderer.initialize();
    if (!isClosed) inited.value = true;
  }

  void _stopCamera() {
    _captureTimer?.cancel();
    _activeMood = _candidateMood = null;
    _consecutive = 0;
    final stream = _localStream;
    _localStream = null;
    localRenderer.srcObject = null;
    cameraReady.value = false;
    for (final track in stream?.getTracks() ?? <webrtc.MediaStreamTrack>[]) {
      track.stop();
    }
    stream?.dispose();
  }

  @override
  void onClose() {
    _stopCamera();
    localRenderer.dispose();
    scrollController.dispose();
    player.dispose();
    super.onClose();
  }

  Future<void> toggleCamera() async {
    if (_opening) return;
    if (cameraReady.value) {
      _stopCamera();
      return;
    }
    _opening = true;
    try {
      final stream = await webrtc.navigator.mediaDevices.getUserMedia({
        'audio': false,
        'video': {'facingMode': 'user', 'width': 640, 'height': 360},
      });
      if (isClosed) {
        for (final track in stream.getTracks()) {
          track.stop();
        }
        await stream.dispose();
        return;
      }
      _localStream = stream;
      localRenderer.srcObject = stream;
      cameraReady.value = true;
      _captureTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => captureCamera(),
      );
      await captureCamera();
    } catch (_) {
      if (!isClosed) _showMessage('摄像头不可用');
    } finally {
      _opening = false;
    }
  }

  Future<void> captureCamera() async {
    final stream = _localStream;
    if (_capturing || stream == null || stream.getVideoTracks().isEmpty) return;
    _capturing = true;
    try {
      final frame = await stream.getVideoTracks().first.captureFrame();
      if (_localStream != stream) return;
      final response = await dataService.postData('/api/camera.json', {
        'data': base64Encode(frame.asUint8List()),
        'current': player.state.playing ? getCurrent()?.id ?? '' : '',
      }, []);
      if (_localStream != stream) return;
      if (!response.isOk()) {
        _stopCamera();
        _showMessage('识别不可用，请检查服务');
        return;
      }
      final result = response.getData();
      final mood = result['mood'] as int?;
      if (mood == null || mood == _activeMood) {
        _candidateMood = null;
        _consecutive = 0;
        return;
      }
      _consecutive = mood == _candidateMood ? _consecutive + 1 : 1;
      _candidateMood = mood;
      // Apply the first result immediately. Require two consistent frames for changes.
      if (_activeMood != null && _consecutive < 2) return;
      final tracks =
          (result['list'] as List)
              .map((raw) => MediaItem.fromJson(raw))
              .where((item) => item.url?.isNotEmpty == true)
              .toList();
      if (tracks.isEmpty) {
        _showMessage('没有可播放的推荐曲目');
        return;
      }
      _activeMood = mood;
      keyword.value = '';
      currentIndex.value = -1;
      currentQueue.value = tracks;
      currentIndex.value = 0;
      autoPlay.value = true;
      tryPlay();
      const styles = ['动感', '抒情', '个性', '舒缓'];
      BotToast.showText(text: '已切换到${styles[mood]}歌单 · ${tracks.first.title}');
    } catch (_) {
      if (_localStream == stream) _stopCamera();
    } finally {
      _capturing = false;
    }
  }

  void _showMessage(String message) {
    BotToast.showCustomNotification(
      duration: Duration(seconds: 5),
      toastBuilder:
          (_) => Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(Icons.error, color: Colors.redAccent),
                  Expanded(child: Text(message)),
                ],
              ),
            ),
          ),
    ); // popup a notification toast;
  }

  void _listenEvent() {
    player.stream.playing.listen((bool playing) {
      if (playing) {
        playerState.value = PlayerState.playing;
      } else {
        playerState.value = PlayerState.paused;
      }
    });

    player.stream.error.listen((String error) {
      playerState.value = PlayerState.error;
      ready.value = false;
    });

    player.stream.position.listen((Duration position) {
      // logger.info("position: $position");
      current.value = position;
      time.value = position.inSeconds;
    });

    player.stream.buffer.listen((Duration position) {
      buffered.value = position;
    });

    player.stream.completed.listen((bool completed) {
      if (!completed || currentQueue.isEmpty) return;
      playerState.value = PlayerState.finished;
      if (loopMode.value == PlayerLoopMode.single) {
        seek(Duration.zero);
        play();
      } else {
        next();
      }
    });

    player.stream.duration.listen((Duration duration) {
      logger.info("duration: $duration");
      if (duration == Duration.zero) {
        // total.value = duration;
        // _showMessage('error_play_current'.tr);
        // next();
        return;
      }
      total.value = duration;
      if (getCurrent() != null) {
        currentQueue[currentIndex.value].duration = duration;
        playerState.value = PlayerState.ready;
        ready.value = true;
      }
      current.value = Duration.zero;
      buffered.value = Duration.zero;
      time.value = 0;
      if (autoPlay.value) {
        play();
      }
      autoPlay.value = true;
    });
  }

  void _sendTrack() async {
    //logger.info("sendTrack: $time.value");
    if (total.value.inSeconds <= 0 ||
        time.value == 0 ||
        time.value % 10 != 0 ||
        getCurrent() == null) {
      return;
    }
    var item = getCurrent()!;
    var uid = await dataService.getDeviceId();
    logger.info("sendTrack: $time.value");
    dataService.getData("/api/log.json", {
      "action": "log",
      "id": item.id,
      "idx": (item.idx).toString(),
      "uid": uid,
      "time": (time.value / total.value.inSeconds).toStringAsFixed(2),
    }, []);
  }

  MediaItem? getCurrent() {
    return currentIndex.value >= 0 && currentIndex.value < currentQueue.length
        ? currentQueue[currentIndex.value]
        : null;
  }

  String _getPlayUrl(String url) {
    // return url;
    if (url.startsWith("http://") || url.startsWith("https://")) {
      return url;
    }
    var url1 = dataService.getBaseUrl() + url;
    return url1;
  }

  Future _updateList(Map<String, dynamic> data) async {
    var list = data["list"] as List;
    // var total = data["total"];
    var queue = list.map((e) => MediaItem.fromJson(e)).toList();
    if (queue.isEmpty) {
      _showMessage('未找到可播放的曲目');
      return;
    }
    final previous = getCurrent();
    final index = queue.indexWhere((item) => item.id == previous?.id);
    currentIndex.value = -1;
    currentQueue.value = queue;
    currentIndex.value = index;
    if (previous != null && index < 0) tryPlay();
  }

  void onReorder(int oldIndex, int newIndex) {
    final currentItem = getCurrent();
    if (oldIndex < newIndex) newIndex--;
    currentQueue.insert(newIndex, currentQueue.removeAt(oldIndex));
    if (currentItem != null) {
      currentIndex.value = currentQueue.indexOf(currentItem);
    }
  }

  void tryPlay() async {
    if (currentQueue.isEmpty) return;
    if (getCurrent() == null) {
      currentIndex.value = 0;
    }
    var item = currentQueue[currentIndex.value];
    favor.value =
        dataService.storage().read<bool>('favorite_${item.id}') ?? false;
    playerState.value = PlayerState.loading;

    logger.info("playUrl: ${item.url},autoPlay: ${autoPlay.value}");
    await player.open(
      Media(
        _getPlayUrl(item.url!),
        extras: {
          'title': item.title,
          'artist': item.artist,
          'album': item.album,
        },
      ),
      play: autoPlay.value,
    );
    scaffoldkey.currentState?.closeEndDrawer();
    // _audioHandler.play();
  }

  Future<void> loadPlaylist() async {
    JsonResponse response = await dataService.getData(
      "/api/search.json",
      {"playable": "1", "keyword": keyword.value},
      [DataOption.showLoading, DataOption.alertWhenFailed],
    );
    if (response.isOk()) {
      await _updateList(response.getData());
    }
  }

  List<String> get suggestions =>
      currentQueue.map((item) => item.title).toList();

  Future<void> keywords(String text) async {
    // logger.info("keywords: $text");
    keyword.value = text;
    await loadPlaylist();
  }

  Future<void> play() async {
    // logger.info("play");
    player.play();
  }

  Future<void> pause() async {
    // logger.info("pause");
    // _audioHandler.pause();
    player.pause();
  }

  void seek(Duration position) {
    // _audioHandler.seek(position);
    player.seek(position);
  }

  void _skip(int step) {
    final size = currentQueue.length;
    if (size == 0) return;
    if (loopMode.value == PlayerLoopMode.shuffle && size > 1) {
      step = 1 + Random().nextInt(size - 1);
    }
    if (size == 1) {
      seek(Duration.zero);
      play();
      return;
    }
    seekFromQueue((currentIndex.value + step) % size);
  }

  void prev() => _skip(-1);

  Future<void> next() async => _skip(1);

  Future<void> forward() async {
    // await _audioHandler.skipToNext();
    final target = current.value + const Duration(seconds: 15);
    player.seek(target > total.value ? total.value : target);
  }

  Future<void> backward() async {
    // await _audioHandler.skipToNext();
    final target = current.value - const Duration(seconds: 15);
    player.seek(target.isNegative ? Duration.zero : target);
  }

  Future<void> togglePlaylist() async {
    scaffoldkey.currentState!.openEndDrawer();
  }

  // FIXME: 关闭播放列表
  // Future<void> closePlaylist() async {
  //   logger.info("closePlaylist");
  //   scaffoldkey.currentState!.closeDrawer();
  // }

  Future<void> toggleFavourite() async {
    final item = getCurrent();
    if (item == null) return;
    favor.value = !favor.value;
    item.isFavor = favor.value;
    await dataService.storage().write('favorite_${item.id}', item.isFavor);
  }

  Future<void> toggleLoopMode() async {
    var i = PlayerLoopMode.values.indexOf(loopMode.value);
    if (i >= PlayerLoopMode.values.length - 1) {
      loopMode.value = PlayerLoopMode.values[0];
    } else {
      loopMode.value = PlayerLoopMode.values[i + 1];
    }
  }

  Future<void> toggleFullscreen() async {
    fullscreen.value = !fullscreen.value;
    await FullScreenWindow.setFullScreen(fullscreen.value);
  }

  void removeFromQueue(int index) {
    logger.info("removeFromQueue: $index");
    if (index == currentIndex.value ||
        index < 0 ||
        index >= currentQueue.length) {
      return;
    }
    currentQueue.removeAt(index);
    if (index < currentIndex.value) currentIndex.value--;
  }

  void seekFromQueue(int index) {
    logger.info("seekFromQueue: $index");
    if (index != currentIndex.value) {
      player.stop();
      currentIndex.value = index;
      autoPlay.value = true;
      tryPlay();
    }
    // _audioHandler.removeQueueItem(song);
  }

  void clearQueue() {
    // _audioHandler.customAction("clearQueue");
  }

  Future<void> setVolume(double value) async {
    // _audioHandler.customAction("setVolume", {"value": value});
    volume.value = value;
    var box = dataService.storage();
    await player.setVolume(volume.value * 100);
    box.write("volume", volume.value);
    // await Hive.box("AppPrefs").put("volume", value);
  }

  Future<void> toggleVolume() async {
    var box = dataService.storage();
    if (volume.value != 0) {
      box.write("volume", volume.value);
      volume.value = 0;
      await player.setVolume(0);
    } else {
      var vol = box.read<double>("volume");
      if (vol == null || vol == 0) {
        vol = 0.8;
      }
      // logger.info(">>>>>>>>>>>>>vol: $vol");
      await player.setVolume(vol * 100);
      volume.value = vol;
    }
  }

  Future<void> mute() async {
    var box = dataService.storage();
    if (volume.value != 0) {
      volume.value = 0;
    } else {
      var vol = box.read<double>("volume");
      if (vol == null || vol == 0) {
        vol = 0.8;
      }
      volume.value = vol;
    }
  }

  Future<void> setSpeed(PlayerSpeed value) async {
    // logger.info("setSpeed: $value");
    speed.value = value;
    player.setRate(speed.value.value);
  }

  Future<void> toggleSpeed() async {
    var i = PlayerSpeed.values.indexOf(speed.value);
    if (i >= PlayerSpeed.values.length - 1) {
      setSpeed(PlayerSpeed.values[0]);
    } else {
      setSpeed(PlayerSpeed.values[i + 1]);
    }
  }

  Future<void> showLyrics() async {}
}
