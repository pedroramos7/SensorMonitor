import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/serial_controller.dart';
import 'skeleton_box.dart';

class SensorSerialNumber extends StatelessWidget {
  const SensorSerialNumber({super.key});
  @override
  Widget build(BuildContext context) => Consumer<SerialController>(
        builder: (context, controller, child) {
          final state = controller.state;
          switch (state) {
            case SerialInitial():
            case SerialLoading():
              return SkeletonBox.serialNumber(context);
            case SerialSuccess(:final serial):
              return SelectableText(
                serial,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              );
            case SerialFailure(:final message):
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: const TextStyle(
                        color: Color(0xFF9D3A19),
                        fontSize: 12,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => context.read<SerialController>().load(),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry'),
                    ),
                  ]);
          }
        },
      );
}
