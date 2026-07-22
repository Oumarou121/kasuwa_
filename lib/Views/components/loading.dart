import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kasuwa/config/appTheme.dart';

class LoadingScreen extends StatefulWidget {
  final bool isFirst;
  const LoadingScreen({super.key, this.isFirst = false});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat(reverse: false);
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
                  Image.asset(
                    'assets/images/splash_image.png',
                    width: 250,
                    height: 250,
                    fit: BoxFit.cover,
                  ),

                  if (!widget.isFirst) ...[
                    const SizedBox(height: 40),

                    Text(
                      tr('loading'),
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: textPrimaryColor,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 40),

                  SizedBox(
                    width: 250,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return LinearProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            primaryColor,
                          ),
                          backgroundColor: cardBackgroundColor.withOpacity(0.5),
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(10),
                        );
                      },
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
}
