import 'package:flutter/material.dart';

class SlideTransitionBanner extends StatefulWidget {
  final Widget child;

  const SlideTransitionBanner({super.key, required this.child});

  @override
  _SlideTransitionBannerState createState() => _SlideTransitionBannerState();
}

class _SlideTransitionBannerState extends State<SlideTransitionBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(position: _animation, child: widget.child);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
