import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_popup/flutter_popup.dart';
import 'package:get/get.dart';
import 'package:media_kit_video/media_kit_video.dart'; // Provides [VideoController] & [Video] etc.
import 'package:mooddrive/pages/widgets/playlist.dart';
import 'package:widget_marquee/widget_marquee.dart';

import '../common/app_icon_icons.dart';
import '../controllers/player.dart';
import './widgets/animated_play_button.dart';
import './widgets/item_image.dart';
import './widgets/vertical_slider.dart';

class PlayerPage extends GetView<PlayerController> {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        key: controller.scaffoldkey,
        endDrawer: Playerlist(),
        //  drawerScrimColor: Colors.red.withAlpha(125),
        body: Obx(() => !controller.inited.value
            ? Column(children: [])
            : Column(children: [
                Expanded(
                  child: Video(
                    controller: controller.videoController,
                    controls: NoVideoControls,
                  ),
                ),
                Container(
                  color: Theme.of(context).bottomSheetTheme.backgroundColor,
                  child: Column(
                    children: [
                      //时间轴
                      Padding(
                        padding: const EdgeInsets.only(
                            left: 15.0, top: 8, right: 15, bottom: 0),
                        child: controller.ready.value
                            ? Obx(() => InkWell(
                                onTap: null,
                                mouseCursor: SystemMouseCursors.click,
                                child: ProgressBar(
                                  timeLabelLocation: TimeLabelLocation.sides,
                                  thumbRadius: 7,
                                  barHeight: 4,
                                  thumbGlowRadius: 15,
                                  baseBarColor: Theme.of(context)
                                      .sliderTheme
                                      .inactiveTrackColor,
                                  bufferedBarColor: Theme.of(context)
                                      .sliderTheme
                                      .valueIndicatorColor,
                                  progressBarColor: Theme.of(context)
                                      .sliderTheme
                                      .activeTrackColor,
                                  thumbColor:
                                      Theme.of(context).sliderTheme.thumbColor,
                                  timeLabelTextStyle:
                                      Theme.of(context).textTheme.titleMedium,
                                  progress: controller.current.value,
                                  total: controller.total.value,
                                  buffered: controller.buffered.value,
                                  onSeek: controller.seek,
                                )))
                            : SizedBox(
                                height: 4,
                              ),
                      ),
                      //播放控制
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 17.0, vertical: 7),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // 图标
                            ItemImage(item: controller.getCurrent()),
                            // 信息
                            Expanded(
                              child: controller.getCurrent() == null
                                  ? const SizedBox()
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          height: 20,
                                          child: Text(
                                            controller.getCurrent()!.title,
                                            maxLines: 1,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ),
                                        SizedBox(
                                          height: 20,
                                          child: Marquee(
                                            id: "${controller.getCurrent()!.id}_mini",
                                            delay: const Duration(
                                                milliseconds: 300),
                                            duration:
                                                const Duration(seconds: 5),
                                            child: Text(
                                              controller.getCurrent()!.artist!,
                                              maxLines: 1,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            //主要控制按钮：居中
                            SizedBox(
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  if (controller.currentQueue.length > 1)
                                    IconButton(
                                      tooltip: 'btn_skip_previous'.tr,
                                      iconSize: 20,
                                      onPressed: () {
                                        controller.prev();
                                      },
                                      icon: Icon(Icons.skip_previous),
                                    ),
                                  IconButton(
                                    tooltip: 'btn_backward'.tr,
                                    iconSize: 20,
                                    onPressed: controller.ready.value
                                        ? () {
                                            controller.backward();
                                          }
                                        : null,
                                    icon: Icon(AppIcon.backward),
                                  ),
                                  SizedBox(
                                      width: 58,
                                      height: 58,
                                      child: Center(
                                          child: AnimatedPlayButton(
                                        iconSize: 43,
                                      ))),
                                  IconButton(
                                    tooltip: 'btn_forward'.tr,
                                    iconSize: 20,
                                    onPressed: controller.ready.value
                                        ? () {
                                            controller.forward();
                                          }
                                        : null,
                                    icon: Icon(AppIcon.forward),
                                  ),
                                  if (controller.currentQueue.length > 1)
                                    IconButton(
                                      tooltip: 'btn_skip_next'.tr,
                                      iconSize: 20,
                                      onPressed: () {
                                        controller.next();
                                      },
                                      icon: Icon(Icons.skip_next),
                                    ),
                                  if (controller.currentQueue.length > 1)
                                    IconButton(
                                      tooltip: 'btn_loop_mode'.tr,
                                      iconSize: 20,
                                      onPressed: controller.toggleLoopMode,
                                      icon: controller.loopMode.value ==
                                              PlayerLoopMode.list
                                          ? Icon(Icons.repeat)
                                          : controller.loopMode.value ==
                                                  PlayerLoopMode.single
                                              ? Icon(Icons.repeat_one)
                                              : Icon(Icons.shuffle),
                                    ),
                                  // IconButton(
                                  //     tooltip: 'btn_dislike'.tr,
                                  //     iconSize: 20,
                                  //     onPressed: controller.toggleFavourite,
                                  //     icon: Obx(() => Icon(
                                  //           controller.favor.value
                                  //               ? Icons.favorite
                                  //               : Icons.favorite_border,
                                  //           color: Theme.of(context)
                                  //               .textTheme
                                  //               .color,
                                  //         ))),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  spacing: 5,
                                  children: [
                                    //  倍速
                                    CustomPopup(
                                      isLongPress: true,
                                      backgroundColor: Colors.white,
                                      content: SizedBox(
                                          width: 90,
                                          height: 150,
                                          child: Obx(() => Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                spacing: 5,
                                                children: PlayerSpeed.values
                                                    .map((e) => controller
                                                                .speed.value ==
                                                            e
                                                        ? FilledButton(
                                                            onPressed: () {
                                                              controller
                                                                  .setSpeed(e);
                                                            },
                                                            child:
                                                                Text(e.label),
                                                          )
                                                        : TextButton(
                                                            onPressed: () {
                                                              controller
                                                                  .setSpeed(e);
                                                            },
                                                            child:
                                                                Text(e.label),
                                                          ))
                                                    .toList(),
                                              ))),
                                      child: Tooltip(
                                        message: 'btn_speed'.tr,
                                        child: TextButton(
                                            onPressed: () {
                                              controller.toggleSpeed();
                                            },
                                            child: Text(
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall,
                                                controller.speed.value.label)),
                                      ),
                                    ),
                                    // 音量控制按钮
                                    CustomPopup(
                                      backgroundColor: Colors.white,
                                      isLongPress: true,
                                      content: SizedBox(
                                          width: 20,
                                          height: 200,
                                          child: Obx(() => VerticalSlider(
                                                value: controller.volume.value,
                                                onChanged: (value) {
                                                  controller.setVolume((value));
                                                },
                                              ))),
                                      child: IconButton(
                                          iconSize: 20,
                                          tooltip: 'btn_volume'.tr,
                                          onPressed: () {
                                            controller.toggleVolume();
                                          },
                                          icon: Obx(() => controller
                                                      .volume.value ==
                                                  0
                                              ? Icon(Icons.volume_off)
                                              : controller.volume.value > 0.5
                                                  ? Icon(Icons.volume_up)
                                                  : Icon(Icons.volume_down))),
                                    ),
                                    // IconButton(
                                    //   iconSize: 20,
                                    //   tooltip: 'btn_screenshot'.tr,
                                    //   onPressed: () {
                                    //     controller.screenshot();
                                    //   },
                                    //   icon: const Icon(AppIcon.camera),
                                    // ),

                                    IconButton(
                                      iconSize: 20,
                                      tooltip: 'btn_playlist'.tr,
                                      onPressed: () {
                                        controller.togglePlaylist();
                                      },
                                      icon: const Icon(Icons.queue_music),
                                    ),

                                    IconButton(
                                      iconSize: 20,
                                      tooltip: 'btn_fullscreen'.tr,
                                      onPressed: () {
                                        controller.toggleFullscreen();
                                      },
                                      icon: Icon(controller.fullscreen.value
                                          ? Icons.fullscreen_exit
                                          : Icons.fullscreen),
                                    ),
                                    // IconButton(
                                    //   tooltip: 'btn_settings'.tr,
                                    //   iconSize: 20,
                                    //   onPressed: () {
                                    //     showDialog<void>(
                                    //         context: context,
                                    //         builder: (BuildContext context) {
                                    //           return const SettingsWidget();
                                    //         });
                                    //   },
                                    //   icon: const Icon(Icons.settings),
                                    // ),
                                  ]),
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              ])));
  }
}
