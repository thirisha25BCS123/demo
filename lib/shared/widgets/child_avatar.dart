import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../features/milestones/domain/models.dart';

class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.child, this.radius = 18});

  final ChildProfile child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.avatarColor(child.avatarColorIndex);
    final photo = child.profilePhotoBase64;
    if (photo == null || photo.isEmpty) {
      return _initial(color);
    }

    final bytes = _decodePhoto(photo);
    if (bytes == null) return _initial(color);

    return Semantics(
      label: '${child.name} profile photo',
      child: ClipOval(
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _fallback(color),
          ),
        ),
      ),
    );
  }

  Uint8List? _decodePhoto(String value) {
    try {
      return base64Decode(value);
    } on FormatException {
      return null;
    }
  }

  Widget _initial(Color color) => CircleAvatar(
    radius: radius,
    backgroundColor: color,
    child: Text(
      child.initial,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: radius * 0.9,
      ),
    ),
  );

  Widget _fallback(Color color) => ColoredBox(
    color: color,
    child: Center(
      child: Text(
        child.initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.9,
        ),
      ),
    ),
  );
}
