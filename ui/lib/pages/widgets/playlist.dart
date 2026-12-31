import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/player.dart';
import './up_next_queue.dart';
import './search.dart';

/// 播放列表
class Playerlist extends GetView<PlayerController> {
  Playerlist({super.key});
  final focus = FocusNode();
  Widget searchChild(x) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 12),
        child: Text(x, style: TextStyle(fontSize: 20, color: Colors.black)),
      );
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(10)),
        border: Border(
          left: BorderSide(color: Theme.of(context).colorScheme.secondary),
          top: BorderSide(color: Theme.of(context).colorScheme.secondary),
          bottom: BorderSide(color: Theme.of(context).colorScheme.secondary),
        ),
        color: Theme.of(context).colorScheme.primaryContainer,
      ),
      margin: const EdgeInsets.only(
        top: 5,
        bottom: 120,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 60,
            child: ColoredBox(
              color: Theme.of(context).canvasColor,
              child: Center(
                  child: Padding(
                padding: const EdgeInsets.only(left: 15.0, right: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'btn_refresh'.tr,
                      iconSize: 20,
                      onPressed: controller.loadPlaylist,
                      icon: Icon(Icons.refresh),
                    ),
                    Expanded(
                        child: Center(
                            child: Text(
                      "playlist_title".tr,
                      style: Theme.of(context).textTheme.titleLarge,
                    ))),
                    Obx(() => IconButton(
                          tooltip: 'btn_loop_mode'.tr,
                          iconSize: 20,
                          onPressed: controller.toggleLoopMode,
                          icon: controller.loopMode.value == PlayerLoopMode.list
                              ? Icon(Icons.repeat)
                              : controller.loopMode.value ==
                                      PlayerLoopMode.single
                                  ? Icon(Icons.repeat_one)
                                  : Icon(Icons.shuffle),
                        )),
                  ],
                ),
              )),
            ),
          ),
          const Expanded(
            child: UpNextQueue(
              isQueueInSlidePanel: false,
            ),
          ),
          //搜索框
          SizedBox(
              height: 60,
              child: ColoredBox(
                  color: Theme.of(context).canvasColor, child: Search()))
        ],
      ),
    );
  }
}
