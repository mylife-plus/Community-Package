import 'package:flutter/foundation.dart';

/// One step field of the Problem form. [id] stays the same while steps
/// before it are removed, so its field keeps its state.
@immutable
class ProblemStep {
  const ProblemStep(this.id, this.text);

  final int id;
  final String text;

  bool get isFilled => text.trim().isNotEmpty;
}

/// The step fields of a Problem, in New Feedback and in the edit sheet: the
/// filled ones, then one empty field for the next step while there are
/// fewer than [max].
class ProblemSteps {
  ProblemSteps({required this.max, List<String> initial = const []}) {
    for (final text in initial.take(max)) {
      _add(text);
    }
    if (_steps.length < max) _add('');
  }

  final int max;
  final _steps = <ProblemStep>[];
  int _nextId = 0;

  List<ProblemStep> get all => List.unmodifiable(_steps);

  int get length => _steps.length;

  /// The filled steps' texts, trimmed, in order.
  List<String> get filled => [
    for (final step in _steps)
      if (step.isFilled) step.text.trim(),
  ];

  bool get anyFilled => _steps.any((step) => step.isFilled);

  /// The step [id] now reads [text]. Filling the last field adds an empty
  /// one below it.
  void edit(int id, String text) {
    final index = _steps.indexWhere((step) => step.id == id);
    if (index < 0) return;
    _steps[index] = ProblemStep(id, text);
    if (index == _steps.length - 1 && _steps[index].isFilled && _steps.length < max) _add('');
  }

  /// The user left the step [id]. An emptied step is removed, unless it is
  /// the empty field at the end. True when a field went.
  bool leave(int id) {
    final index = _steps.indexWhere((step) => step.id == id);
    if (index < 0 || index == _steps.length - 1 || _steps[index].isFilled) return false;
    _steps.removeAt(index);
    // Removing a step from a full list leaves no empty field at the end.
    if (_steps.last.isFilled) _add('');
    return true;
  }

  void _add(String text) => _steps.add(ProblemStep(_nextId++, text));
}
