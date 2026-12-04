import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../courses/learning_domain.dart';
import 'models.dart';

/// Read access to published courses. Firestore-backed in a later step.
abstract interface class CourseRepository {
  List<Course> get all;
  Course? byId(String id);
  List<Course> byDomain(LearningDomain domain);
}

/// Starter courses plus teacher courses approved by an administrator.
/// Notifies listeners when the approved set changes.
class InMemoryCourseRepository extends ChangeNotifier
    implements CourseRepository {
  InMemoryCourseRepository(List<Course> courses)
    : _starter = List.unmodifiable(courses);

  final List<Course> _starter;
  List<Course> _published = const [];

  @override
  List<Course> get all => [..._starter, ..._published];

  void setPublished(List<Course> courses) {
    _published = List.unmodifiable(courses);
    notifyListeners();
  }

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
Future<InMemoryCourseRepository> loadStarterCourses(AssetBundle bundle) async =>
    InMemoryCourseRepository(
      parseCourses(await bundle.loadString(starterCoursesAsset)),
    );
