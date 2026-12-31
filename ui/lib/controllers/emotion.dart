import 'package:get/get.dart';
import 'package:logging/logging.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;

/*
 * 控制器
 */
class EmotionController extends GetxController {
  final logger = Logger('EmotionController');

  var count = 0.obs;
  var ready = false.obs;
  var message = "".obs;

  List<webrtc.MediaDeviceInfo>? _mediaDevicesList;
  webrtc.MediaStream? _localStream;
  final localRenderer = webrtc.RTCVideoRenderer();

  increment() {
    count++;
    update();
  }

  decrement() => count--;

  @override
  void onInit() {
    super.onInit();
    initRenderers();
    webrtc.navigator.mediaDevices.ondevicechange = (event) async {
      logger.info('++++++ ondevicechange ++++++');
      _mediaDevicesList =
          await webrtc.navigator.mediaDevices.enumerateDevices();
    };
  }

  void initRenderers() async {
    await localRenderer.initialize();
  }

  listCameras() async {}

  useCamera() async {
    if (_localStream != null) return;
    final mediaConstraints = <String, dynamic>{
      'audio': false,
      'video': {
        'facingMode': 'user',
        'width': {'min': 320, 'ideal': 640, 'max': 1280},
        'height': {'min': 240, 'ideal': 360, 'max': 720},
        'frameRate': {'ideal': 30, 'max': 60},
      },
    };

    try {
      var stream = await webrtc.navigator.mediaDevices.getUserMedia(
        mediaConstraints,
      );
      logger.info(stream);
      _mediaDevicesList =
          await webrtc.navigator.mediaDevices.enumerateDevices();
      for (var device in _mediaDevicesList!) {
        logger.info("${device.deviceId} ${device.label} ${device.kind} ");
      }
      _localStream = stream;
      localRenderer.srcObject = _localStream;
      ready.value = true;
    } catch (e) {
      logger.info(e.toString());
    }
  }

  @override
  void onClose() {
    _localStream?.getTracks().forEach((track) => track.stop());
    _localStream?.dispose();
    localRenderer.dispose();
    webrtc.navigator.mediaDevices.ondevicechange = null;
    super.onClose();
  }
}
