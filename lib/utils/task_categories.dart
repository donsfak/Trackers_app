import 'package:flutter/material.dart';
import 'package:trackers_app/utils/extensions.dart';

enum TaskCategories {
  education,
  health,
  shopping,
  travel,
  home,
  social,
  personal,
  work,
  sport,
}

extension TaskCategoriesExtension on TaskCategories {
  IconData get icon {
    switch (this) {
      case TaskCategories.education:
        return Icons.school;
      case TaskCategories.health:
        return Icons.favorite;
      case TaskCategories.shopping:
        return Icons.shopping_bag;
      case TaskCategories.travel:
        return Icons.flight;
      case TaskCategories.home:
        return Icons.home;
      case TaskCategories.social:
        return Icons.people;
      case TaskCategories.personal:
        return Icons.person;
      case TaskCategories.work:
        return Icons.work;
      case TaskCategories.sport:
        return Icons.sports_gymnastics;
    }
  }

  String get label => name.capitalize();

  static TaskCategories stringToCategory(String name) {
    try {
      return TaskCategories.values.firstWhere(
        (category) => category.name == name,
      );
    } catch (e) {
      return TaskCategories
          .home; // Retourne une valeur par défaut en cas d'erreur
    }
  }
}
