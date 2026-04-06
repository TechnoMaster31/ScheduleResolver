class ScheduleAnalysis {

  final String conflicts;
  final String rankedTasks;
  final String recommendSchedule;
  final String explanation;


  ScheduleAnalysis ({
    required this.conflicts,
    required this.rankedTasks,
    required this.recommendSchedule,
    required this.explanation
});
}