import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kasuwa/Views/components/help.dart';
import 'package:kasuwa/config/appTheme.dart';

class MaintenanceScreen extends StatefulWidget {
  final String adminNumber;
  const MaintenanceScreen({super.key, required this.adminNumber});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat(reverse: false);

    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: darkColor,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                darkColor,
                darkColor.withOpacity(0.9),
                cardBackgroundColor.withOpacity(0.8),
              ],
              stops: const [0.1, 0.5, 0.9],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: _animation,
                    child: Image.asset(
                      'assets/images/splash_image.png',
                      width: 250,
                      height: 250,
                      fit: BoxFit.cover,
                    ),
                  ),

                  const SizedBox(height: 40),

                  Text(
                    tr('maintenance_title'),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: textPrimaryColor,
                      letterSpacing: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    tr('maintenance_message'),
                    style: TextStyle(
                      fontSize: 18,
                      color: textSecondaryColor,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 10),

                  Text(
                    tr('maintenance_back'),
                    style: TextStyle(
                      fontSize: 16,
                      color: textSecondaryColor,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 40),

                  _buildProgressIndicator(),

                  const SizedBox(height: 30),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: cardBackgroundColor.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: primaryColor.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          tr('help'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: textPrimaryColor,
                          ),
                        ),

                        const SizedBox(height: 10),

                        TextButton(
                          onPressed: () {
                            showContactDialog(
                              context,
                              widget.adminNumber,
                              null,
                            );
                          },
                          child: Text(
                            tr('contact_us'),
                            style: TextStyle(fontSize: 16, color: primaryColor),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  ElevatedButton.icon(
                    onPressed: () {},
                    icon: Icon(Icons.refresh, color: textPrimaryColor),
                    label: Text(
                      tr('check_status'),
                      style: TextStyle(color: textPrimaryColor),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Column(
      children: [
        SizedBox(
          width: 250,
          child: LinearProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            backgroundColor: cardBackgroundColor.withOpacity(0.5),
            minHeight: 10,
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        const SizedBox(height: 15),

        Text(
          tr('progress'),
          style: TextStyle(color: textSecondaryColor, fontSize: 14),
        ),
      ],
    );
  }
}
