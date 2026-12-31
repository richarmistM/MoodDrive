import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';

import '../controllers/emotion.dart';

class EmotionPage extends GetView<EmotionController> {
  const EmotionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: LayoutBuilder(
        builder: (context, constraints) {
          // 取宽度和高度的最小值作为正方形的边长
          double sideLength = constraints.maxWidth < constraints.maxHeight
              ? constraints.maxWidth
              : constraints.maxHeight;
          return SizedBox(
              width: sideLength,
              height: sideLength,
              child: Obx(
                () => Stack(children: <Widget>[
                  ClipOval(
                      child: RTCVideoView(
                    controller.localRenderer,
                    mirror: false,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  )),
                  ClipOval(
                    // 圆形
                    child: Container(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.grey,
                              width: 1.0,
                            ))),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () async {
                          controller.useCamera();
                        },
                        child: controller.ready.value
                            ? Text('ready'.tr)
                            : Text('not ready'.tr),
                      )
                    ],
                  ),
                ]),
              ));
        },
      )),
    );
  }
}
