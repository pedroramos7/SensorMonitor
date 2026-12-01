import 'package:flutter/material.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    required this.label,
  });

  factory SkeletonBox.serialNumber(BuildContext context, {Key? key}) {
    final text = TextPainter(
      text: TextSpan(
        text: 'SN-0000-0000',
        style: DefaultTextStyle.of(context).style.merge(const TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            )),
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final size = text.size;
    text.dispose();
    return SkeletonBox(
      key: key,
      width: size.width,
      height: size.height,
      label: 'Loading serial number',
    );
  }

  final double width;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: label,
        child: ExcludeSemantics(
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: const Color(0xFFE7EBE4),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      );
}

class SkeletonPlaceholder extends StatelessWidget {
  const SkeletonPlaceholder({
    super.key,
    required this.isLoading,
    required this.label,
    required this.child,
  });

  final bool isLoading;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        heightFactor: 1,
        child: Stack(
          children: [
            ExcludeSemantics(
              excluding: isLoading,
              child: IgnorePointer(
                ignoring: isLoading,
                child: Opacity(opacity: isLoading ? 0 : 1, child: child),
              ),
            ),
            if (isLoading)
              Positioned.fill(
                child: SkeletonBox(
                  width: double.infinity,
                  height: double.infinity,
                  label: label,
                ),
              ),
          ],
        ),
      );
}
