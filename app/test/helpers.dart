import 'dart:io';

import 'package:ai_learning_app/features/learning/course_repository.dart';

/// The real bundled starter content, read straight from disk.
InMemoryCourseRepository starterCourses() => InMemoryCourseRepository(
  parseCourses(File(starterCoursesAsset).readAsStringSync()),
);
