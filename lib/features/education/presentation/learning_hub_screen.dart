import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../activities/presentation/activities_screen.dart';
import 'education_screen.dart';

enum _LearningHubSection { play, learn }

class LearningHubScreen extends StatefulWidget {
  const LearningHubScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LearningHubScreen> createState() => _LearningHubScreenState();
}

class _LearningHubScreenState extends State<LearningHubScreen> {
  _LearningHubSection _section = _LearningHubSection.play;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<_LearningHubSection>(
              key: const ValueKey('learning-hub-mode'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: _LearningHubSection.play,
                  icon: Icon(Icons.toys_outlined),
                  label: Text('Play'),
                ),
                ButtonSegment(
                  value: _LearningHubSection.learn,
                  icon: Icon(Icons.menu_book_outlined),
                  label: Text('Learn'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (selection) =>
                  setState(() => _section = selection.first),
            ),
          ),
          Expanded(
            child: _section == _LearningHubSection.play
                ? ActivitiesScreen(controller: widget.controller)
                : EducationScreen(controller: widget.controller),
          ),
        ],
      ),
    );
  }
}
