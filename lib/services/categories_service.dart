import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserCategory {
  final String id;
  final String name;
  final String icon; // emoji
  final String color; // hex string
  final List<String> filePaths;

  const UserCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.filePaths,
  });

  UserCategory copyWith({
    String? name,
    String? icon,
    String? color,
    List<String>? filePaths,
  }) => UserCategory(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    filePaths: filePaths ?? this.filePaths,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'filePaths': filePaths,
  };

  factory UserCategory.fromJson(Map<String, dynamic> j) => UserCategory(
    id: j['id'] as String,
    name: j['name'] as String,
    icon: j['icon'] as String? ?? '📁',
    color: j['color'] as String? ?? '#2F6BFF',
    filePaths: List<String>.from(j['filePaths'] as List? ?? []),
  );
}

class CategoriesService {
  static const _key = 'user_categories';

  static Future<List<UserCategory>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    return raw.map((s) {
      try {
        return UserCategory.fromJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<UserCategory>().toList();
  }

  static Future<void> _save(List<UserCategory> cats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, cats.map((c) => jsonEncode(c.toJson())).toList());
  }

  static Future<UserCategory> create({
    required String name,
    required String icon,
    required String color,
  }) async {
    final cats = await getAll();
    final cat = UserCategory(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      icon: icon,
      color: color,
      filePaths: [],
    );
    cats.add(cat);
    await _save(cats);
    return cat;
  }

  static Future<void> update(UserCategory updated) async {
    final cats = await getAll();
    final idx = cats.indexWhere((c) => c.id == updated.id);
    if (idx >= 0) cats[idx] = updated;
    await _save(cats);
  }

  static Future<void> delete(String id) async {
    final cats = await getAll();
    cats.removeWhere((c) => c.id == id);
    await _save(cats);
  }

  static Future<void> addFile(String categoryId, String filePath) async {
    final cats = await getAll();
    final idx = cats.indexWhere((c) => c.id == categoryId);
    if (idx < 0) return;
    final paths = List<String>.from(cats[idx].filePaths);
    if (!paths.contains(filePath)) paths.insert(0, filePath);
    cats[idx] = cats[idx].copyWith(filePaths: paths);
    await _save(cats);
  }

  static Future<void> removeFile(String categoryId, String filePath) async {
    final cats = await getAll();
    final idx = cats.indexWhere((c) => c.id == categoryId);
    if (idx < 0) return;
    final paths = List<String>.from(cats[idx].filePaths)..remove(filePath);
    cats[idx] = cats[idx].copyWith(filePaths: paths);
    await _save(cats);
  }

  static Future<void> rename(String id, String newName) async {
    final cats = await getAll();
    final idx = cats.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    cats[idx] = cats[idx].copyWith(name: newName);
    await _save(cats);
  }
}
