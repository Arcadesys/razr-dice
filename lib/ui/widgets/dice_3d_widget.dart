import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_cube/flutter_cube.dart' as cube;

/// Maps die sides to asset filename (d100 uses d10).
String _objAssetForSides(int sides) {
  if (sides == 100) return 'assets/obj/d10.obj';
  return 'assets/obj/d$sides.obj';
}

/// 3D dice roll widget: shows one or more dice, animates rotation when [isRolling].
class Dice3dWidget extends StatefulWidget {
  const Dice3dWidget({
    super.key,
    required this.selection,
    required this.isRolling,
    this.size = 200,
  });

  final List<int> selection;
  final bool isRolling;
  final double size;

  @override
  State<Dice3dWidget> createState() => _Dice3dWidgetState();
}

class _Dice3dWidgetState extends State<Dice3dWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final List<cube.Object> _objects = [];
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didUpdateWidget(Dice3dWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !_animController.isAnimating) {
      _startRollAnimation();
    }
  }

  void _startRollAnimation() {
    for (final obj in _objects) {
      obj.rotation.x = _rng.nextDouble() * 4 * pi;
      obj.rotation.y = _rng.nextDouble() * 4 * pi;
      obj.rotation.z = _rng.nextDouble() * 4 * pi;
      obj.updateTransform();
    }
    _animController.forward(from: 0);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selection.isEmpty) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(
          child: Text('Add dice', textScaler: TextScaler.linear(1.2)),
        ),
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: cube.Cube(
        key: ValueKey(widget.selection.toString()),
        onSceneCreated: (cube.Scene scene) {
          scene.camera.position.z = 5;
          scene.light.position.setFrom(cube.Vector3(0, 0, 10));
          _objects.clear();
          final n = widget.selection.length;
          final spacing = 1.8;
          final start = -(n - 1) * spacing / 2;
          for (var i = 0; i < n; i++) {
            final sides = widget.selection[i];
            final obj = cube.Object(
              fileName: _objAssetForSides(sides),
              isAsset: true,
              position: cube.Vector3(start + i * spacing, 0, 0),
              lighting: true,
            );
            scene.world.add(obj);
            _objects.add(obj);
          }
          scene.update();
          if (widget.isRolling) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && widget.isRolling) _startRollAnimation();
            });
          }
        },
        interactive: false,
      ),
    );
  }
}
