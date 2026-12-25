import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/models.dart';

final repositoryProvider = Provider<RoomRepository>((_) => throw UnimplementedError());

class RoomRepository {
  RoomRepository(this.prefs);
  final SharedPreferences prefs;
  Room load() {
    final raw = prefs.getString('room');
    return raw == null ? const Room() : Room.fromJson(jsonDecode(raw));
  }
  Future<bool> save(Room room) => prefs.setString('room', jsonEncode(room.toJson()));
}
