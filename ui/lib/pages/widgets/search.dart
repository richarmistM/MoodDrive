import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/player.dart';

class Search extends GetView<PlayerController> {
  Search({super.key});

  final SearchController searchController = SearchController();

  @override
  Widget build(BuildContext context) {
    return SearchAnchor(
      viewOnSubmitted: (text) {
        controller.keywords(text);
        searchController.closeView(text);
      },
      searchController: searchController,
      builder: (BuildContext context, SearchController searchController) {
        return InkWell(
            onTap: searchController.openView,
            mouseCursor: SystemMouseCursors.click,
            child: Container(
                padding: const EdgeInsets.only(left: 15.0, right: 15),
                child: Row(
                  spacing: 10,
                  children: [
                    Icon(Icons.search),
                    searchController.text.isEmpty
                        ? Text('search_hint'.tr)
                        : Text(searchController.value.text),
                  ],
                )));
      },
      suggestionsBuilder:
          (BuildContext context, SearchController searchController) {
        // return List<ListTile>.generate(5, (int index) {
        //   final String item = 'item $index';
        //   return ListTile(
        //     title: Text(item),
        //     onTap: () {
        //       searchController.closeView(item);
        //     },
        //   );
        // });
        var result = List<ListTile>.from(controller.suggestions
            .map((e) => ListTile(
                  title: Text(e),
                  onTap: () {
                    controller.keywords(e);
                    searchController.closeView(e);
                  },
                ))
            .toList());
        // print("result: $result");
        return result;
      },
    );
  }
}
