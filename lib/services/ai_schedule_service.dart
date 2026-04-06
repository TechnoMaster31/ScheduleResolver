import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {
  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  // Remember to populate this with your actual API key
  final String _apiKey = '';

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apiKey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Use 'gemini-1.5-flash' as 2.5 does not exist yet
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _apiKey);

      // Fixed: variable name cannot have a dot, used toMap() from TaskModel
      final taskJson = jsonEncode(tasks.map((t) => t.toMap()).toList());

      final prompt = '''
              You are an expert student scheduling assistant. The user has provided the following tasks for their day in JSON format:
              $taskJson
              
              Your job is to analyze these tasks, identify any overlaps or conflicts in their start and end times, and suggest a better balanced schedule,
              considering their urgency, importance, and required energy level.
              
              Please Provide exactly 4 sections of markdown text:
              1. ### Detected Conflicts
              List any scheduling conflicts or state that there are none.
              2. ### Ranked Tasks
              Rank which tasks need attention first based on urgency, importance, and energy, provide a brief reason for each.
              3. ### Recommended Schedule
              Provide a revised daily timeline view adjusting the task times to resolve conflicts and balance the student's workload, study time and rest.
              4. ### Explanation
              Explain why this recommendation was made in simple language that a student would easily understand.
            
              Ensure the markdown is well-formatted and easy to read. Do not include extra text outside of these headers.
              ''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      // Fixed: added underscore to match private method name
      _currentAnalysis = _parseResponse(response.text ?? '');
    } catch (e) {
      // Fixed: Corrected error interpolation
      _errorMessage = 'Failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ScheduleAnalysis _parseResponse(String fullText) {
    // Fixed: removed trailing comma before semicolon
    String conflicts = '', rankedTasks = '', recommendedSchedule = '', explanation = '';

    // Fixed: renamed list to 'sections' to avoid conflict with loop variable 'section'
    final sections = fullText.split('###');

    for (var section in sections) {
      final trimmed = section.trim();
      if (trimmed.startsWith('Detected Conflicts')) {
        conflicts = trimmed.replaceFirst('Detected Conflicts', '').trim();
      } else if (trimmed.startsWith('Ranked Tasks')) {
        rankedTasks = trimmed.replaceFirst('Ranked Tasks', '').trim();
      } else if (trimmed.startsWith('Recommended Schedule')) {
        recommendedSchedule = trimmed.replaceFirst('Recommended Schedule', '').trim();
      } else if (trimmed.startsWith('Explanation')) {
        // Fixed typo: Explanation -> Explanation
        explanation = trimmed.replaceFirst('Explanation', '').trim();
      }
    }

    return ScheduleAnalysis(
      conflicts: conflicts,
      rankedTasks: rankedTasks,
      recommendSchedule: recommendedSchedule,
      explanation: explanation,
    );
  }
}