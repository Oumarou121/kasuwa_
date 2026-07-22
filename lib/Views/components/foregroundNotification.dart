import 'package:kasuwa/Views/mainScreen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForegroundNotification extends StatelessWidget {
  final String title;
  final String body;
  final String type;
  final OverlayEntry? entry;

  const ForegroundNotification({
    super.key,
    required this.title,
    required this.body,
    required this.type,
    this.entry,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            elevation: 6,
            child: InkWell(
              onTap: () {
                // Retire la notification au clic
                debugPrint("Message type : $type");
                if (entry != null && entry!.mounted) {
                  entry!.remove();
                }

                if (Get.currentRoute == '/MainScreen') {
                  MainScreenController.instance.changeIndex(
                    (type == "admin" || type == "message") ? 2 : 3,
                  );
                } else {
                  Get.offAll(
                    () => MainScreen(
                      initialIndex: (type == "admin" || type == "message")
                          ? 2
                          : 3,
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            body,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
