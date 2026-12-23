import 'package:flutter/material.dart';

const Map<String, IconData> kCategoryIcons = {
  'person': Icons.person_outline,
  'work': Icons.work_outline,
  'favorite': Icons.favorite_border,
  'shopping_bag': Icons.shopping_bag_outlined,
  'home': Icons.home_outlined,
  'payments': Icons.payments_outlined,
  'school': Icons.school_outlined,
  'fitness_center': Icons.fitness_center_outlined,
  'flight': Icons.flight_outlined,
  'star': Icons.star_outline,
  'bookmark': Icons.bookmark_outline,
  'bolt': Icons.bolt_outlined,
  'calendar_today': Icons.calendar_today_outlined,
  'build': Icons.build_outlined,
  'pets': Icons.pets_outlined,
  'local_cafe': Icons.local_cafe_outlined,
};

IconData categoryIconFromKey(String key) =>
    kCategoryIcons[key] ?? Icons.folder_outlined;

@immutable
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.iconKey = 'person',
    this.colorValue = 0xFFFFFFFF,
    this.isSystem = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String subtitle;
  final String iconKey;
  final int colorValue;
  final bool isSystem;
  final int sortOrder;

  Color get color => Color(colorValue);
  IconData get iconData => categoryIconFromKey(iconKey);

  CategoryItem copyWith({
    String? id,
    String? name,
    String? subtitle,
    String? iconKey,
    int? colorValue,
    bool? isSystem,
    int? sortOrder,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isSystem: isSystem ?? this.isSystem,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isSystem': isSystem,
        'sortOrder': sortOrder,
      };

  factory CategoryItem.fromJson(Map<String, dynamic> json) => CategoryItem(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: json['subtitle'] as String? ?? '',
        iconKey: json['iconKey'] as String? ?? 'folder',
        colorValue: json['colorValue'] as int? ?? 0xFFFFFFFF,
        isSystem: json['isSystem'] as bool? ?? false,
        sortOrder: json['sortOrder'] as int? ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryItem &&
          id == other.id &&
          name == other.name &&
          subtitle == other.subtitle &&
          iconKey == other.iconKey &&
          colorValue == other.colorValue &&
          isSystem == other.isSystem &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode =>
      Object.hash(id, name, subtitle, iconKey, colorValue, isSystem, sortOrder);
}
