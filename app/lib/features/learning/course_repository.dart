import 'dart:convert';

import 'package:flutter/services.dart';

import '../courses/learning_domain.dart';
import 'models.dart';

/// Read access to published courses. Firestore-backed in a later step.
abstract interface class CourseRepository {
  List<Course> get all;
  Course? byId(String id);
  List<Course> byDomain(LearningDomain domain);
}

class InMemoryCourseRepository implements CourseRepository {
  InMemoryCourseRepository(List<Course> courses)
    : all = List.unmodifiable(courses);

  @override
  final List<Course> all;

  @override
  Course? byId(String id) => all.where((c) => c.id == id).firstOrNull;

  @override
  List<Course> byDomain(LearningDomain domain) =>
      all.where((c) => c.domain == domain).toList();
}

const starterCoursesAsset = 'assets/content/courses.json';

List<Course> parseCourses(String json) => [
  for (final c
      in (jsonDecode(json) as Map<String, Object?>)['courses']! as List)
    Course.fromJson(c as Map<String, Object?>),
];

/// Loads the starter courses bundled with the app.
Future<CourseRepository> loadStarterCourses(AssetBundle bundle) async =>
    InMemoryCourseRepository(
      parseCourses(await bundle.loadString(starterCoursesAsset)),
    );
