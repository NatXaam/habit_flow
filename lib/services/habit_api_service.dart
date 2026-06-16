import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String _baseUrl = 'http://10.0.2.2/habitflow2-api/public/api';

class HabitFromApi {
  final int id;
  String name;
  String icon;
  Color color;
  String category;
  List<String> completions;

  HabitFromApi({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.category,
    required this.completions,
  });

  factory HabitFromApi.fromJson(Map<String, dynamic> json) {
    final hex = (json['color'] as String).replaceAll('#', '');
    final colorValue = int.parse('FF$hex', radix: 16);
    return HabitFromApi(
      id:          json['id'],
      name:        json['name'],
      icon:        json['icon'],
      color:       Color(colorValue),
      category:    json['category'] ?? 'General',
      completions: List<String>.from(json['completions'] ?? []),
    );
  }

  String get todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get completedToday => completions.contains(todayKey);

  int get streak {
    int s = 0;
    final today = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final d = today.subtract(Duration(days: i));
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (completions.contains(key)) { s++; } else { break; }
    }
    return s;
  }
}

class HabitApiService {
  static final _headers = {'Content-Type': 'application/json'};

  static Future<List<HabitFromApi>> getHabits() async {
    final res = await http.get(Uri.parse('$_baseUrl/habits'));
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((j) => HabitFromApi.fromJson(j)).toList();
    }
    throw Exception('Error: ${res.statusCode}');
  }

   static Future<HabitFromApi> createHabit({
    required String name,
    required String icon,
    required String color,
    required String category,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/habits'),
      headers: _headers,
      body: jsonEncode({'name': name, 'icon': icon, 'color': color, 'category': category}),
    );
    if (res.statusCode == 201) return HabitFromApi.fromJson(jsonDecode(res.body));
    throw Exception('Error: ${res.statusCode}');
  }

  static Future<void> deleteHabit(int id) async {
    await http.delete(Uri.parse('$_baseUrl/habits/$id'));
  }

  static Future<bool> toggleHabit(int id) async {
    final res = await http.post(Uri.parse('$_baseUrl/habits/$id/toggle'));
    if (res.statusCode == 200) return jsonDecode(res.body)['completed'] as bool;
    throw Exception('Error: ${res.statusCode}');
  }
  // Helpers moved here (no nested class)
  static Color colorFromHex(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }

  static String colorToHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
  }

  static Future<void> updateHabit({
    required int id,
    required String name,
    required String icon,
    required String color,
    required String category,
  }) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/habits/$id'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'icon': icon,
        'color': color,
        'category': category,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Error al actualizar');
    }
  }
}