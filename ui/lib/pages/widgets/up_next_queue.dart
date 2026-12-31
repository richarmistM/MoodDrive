import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:widget_marquee/widget_marquee.dart';

import '../../controllers/player.dart';
import '../../models/item.dart';

class UpNextQueue extends GetView<PlayerController> {
  const UpNextQueue(
      {super.key,
      this.onReorderEnd,
      this.onReorderStart,
      this.isQueueInSlidePanel = true});
  final void Function(int)? onReorderStart;
  final void Function(int)? onReorderEnd;
  final bool isQueueInSlidePanel;

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      footer: SizedBox(height: Get.mediaQuery.padding.bottom),
      scrollController:
          isQueueInSlidePanel ? controller.scrollController : null,
      onReorder: (int oldIndex, int newIndex) {
        controller.onReorder(oldIndex, newIndex);
      },
      onReorderStart: onReorderStart,
      onReorderEnd: onReorderEnd,
      itemCount: controller.currentQueue.length,
      padding: EdgeInsets.only(
          top: isQueueInSlidePanel ? 55 : 0,
          bottom: isQueueInSlidePanel ? 80 : 0),
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final homeScaffoldContext = controller.scaffoldkey.currentContext!;
        // print("${controller.currentQueue[index]} $index");
        var item = controller.currentQueue[index];

        return Material(
          key: ValueKey(item.id),
          child: Obx(
            () => Dismissible(
              key: Key(item.id),
              direction: DismissDirection.horizontal,
              confirmDismiss: (direction) async =>
                  controller.currentIndex.value != index,
              onDismissed: (direction) {
                controller.removeFromQueue(index);
              },
              child: ListTile(
                onTap: () {
                  controller.seekFromQueue(index);
                },
                contentPadding: EdgeInsets.only(top: 0, left: 10, right: 25),
                tileColor: controller.currentIndex.value == index
                    ? Theme.of(homeScaffoldContext).colorScheme.secondary
                    : Theme.of(homeScaffoldContext)
                        .bottomSheetTheme
                        .backgroundColor,
                leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary,
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: item.type == MediaType.audio
                        ? Icon(Icons.music_note)
                        : Icon(Icons.movie)),
                title: Marquee(
                  delay: const Duration(milliseconds: 300),
                  duration: const Duration(seconds: 5),
                  id: "queue_${item.id}",
                  child: Text(
                    controller.currentQueue[index].title,
                    maxLines: 1,
                    style: Theme.of(homeScaffoldContext).textTheme.titleMedium,
                  ),
                ),
                subtitle: Text(
                  "${item.artist}",
                  maxLines: 1,
                  style: controller.currentIndex.value == index
                      ? Theme.of(homeScaffoldContext)
                          .textTheme
                          .titleSmall!
                          .copyWith(
                              color: Theme.of(homeScaffoldContext)
                                  .textTheme
                                  .titleMedium!
                                  .color!
                                  .withValues(alpha: 0.35))
                      : Theme.of(homeScaffoldContext).textTheme.titleSmall,
                ),
                trailing: Container(
                  padding: EdgeInsets.only(right: 25, left: 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // const Icon(
                      //   Icons.drag_handle,
                      // ),
                      controller.currentIndex.value == index
                          ? const Icon(
                              Icons.equalizer,
                              color: Colors.white,
                            )
                          : Text(
                              "",
                              style: Theme.of(homeScaffoldContext)
                                  .textTheme
                                  .titleSmall,
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
