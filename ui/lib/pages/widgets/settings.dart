import 'package:flutter/material.dart';
import 'package:get/get.dart';

import './custom_expansion_tile.dart';
import './common_dialog_widget.dart';

class SettingsWidget extends StatelessWidget {
  const SettingsWidget({super.key, this.isBottomNavActive = false});
  final bool isBottomNavActive;

  @override
  Widget build(BuildContext context) {
    return CommonDialog(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "settings".tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(
              child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 200, top: 20),
            children: [
              CustomExpansionTile(
                title: "personalisation".tr,
                icon: Icons.palette,
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 5, right: 10),
                    title: Text("themeMode".tr),
                    subtitle: Obx(
                      () => Text("dynamic".tr,
                          style: Theme.of(context).textTheme.bodyMedium),
                    ),
                    onTap: () => {},
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 5, right: 10),
                    title: Text("language".tr),
                    subtitle: Text("languageDes".tr,
                        style: Theme.of(context).textTheme.bodyMedium),
                    // trailing: Obx(
                    //   () => DropdownButton(
                    //     menuMaxHeight: Get.height - 250,
                    //     dropdownColor: Theme.of(context).cardColor,
                    //     underline: const SizedBox.shrink(),
                    //     style: Theme.of(context).textTheme.titleSmall,
                    //     value: settingsController.currentAppLanguageCode.value,
                    //     items: langMap.entries
                    //         .map((lang) => DropdownMenuItem(
                    //               value: lang.key,
                    //               child: Text(lang.value),
                    //             ))
                    //         .whereType<DropdownMenuItem<String>>()
                    //         .toList(),
                    //     selectedItemBuilder: (context) =>
                    //         langMap.entries.map<Widget>((item) {
                    //       return Container(
                    //         alignment: Alignment.centerRight,
                    //         constraints: const BoxConstraints(minWidth: 50),
                    //         child: Text(
                    //           item.value,
                    //         ),
                    //       );
                    //     }).toList(),
                    //     onChanged: settingsController.setAppLanguage,
                    //   ),
                    // ),
                  ),
                ],
              ),
              CustomExpansionTile(
                  title: "content".tr, icon: Icons.music_video, children: []),
              CustomExpansionTile(
                title: "music&Playback".tr,
                icon: Icons.music_note,
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 5, right: 10),
                    title: Text("streamingQuality".tr),
                    subtitle: Text("streamingQualityDes".tr,
                        style: Theme.of(context).textTheme.bodyMedium),
                    trailing: Obx(
                      () => DropdownButton(
                        dropdownColor: Theme.of(context).cardColor,
                        underline: const SizedBox.shrink(),
                        value: "low",
                        items: [
                          DropdownMenuItem(value: "low", child: Text("low".tr)),
                          DropdownMenuItem(
                            value: "high",
                            child: Text("high".tr),
                          ),
                        ],
                        onChanged: (value) {},
                      ),
                    ),
                    onLongPress: () {},
                  ),
                ],
              ),
            ],
          )),
          Padding(
            padding: const EdgeInsets.only(bottom: 20.0),
            child: Text(
              "1.0.0 ${"by".tr} anandnet",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
