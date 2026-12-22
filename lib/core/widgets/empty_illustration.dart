import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

enum EmptyArt { bag, store, parcel, search, heart, pin, bell, review }

class EmptyIllustration extends StatelessWidget {
  const EmptyIllustration(this.art, {super.key, this.height = 128});

  final EmptyArt art;
  final double height;

  @override
  Widget build(BuildContext context) {
    final animate =
        !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: height * 1.25,
        child: Lottie.asset(
          'assets/motion/${art.name}.json',
          animate: animate,
          repeat: animate,
          frameRate: FrameRate.composition,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
