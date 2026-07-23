import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/preferences.dart';
import 'models/custom_tasbih.dart';
import 'package:uuid/uuid.dart';

final tasbihListProvider = NotifierProvider<TasbihListNotifier, List<CustomTasbih>>(TasbihListNotifier.new);

class TasbihListNotifier extends Notifier<List<CustomTasbih>> {
  @override
  List<CustomTasbih> build() {
    return ref.read(appPreferencesProvider).customTasbihs;
  }

  void addTasbih(String name, int target) {
    final newTasbih = CustomTasbih(
      id: const Uuid().v4(),
      name: name,
      target: target,
      count: 0,
    );
    state = [...state, newTasbih];
    ref.read(appPreferencesProvider).saveCustomTasbihs(state);
  }

  void updateTasbih(String id, {String? name, int? target, int? count}) {
    state = state.map((t) {
      if (t.id == id) {
        return t.copyWith(name: name, target: target, count: count);
      }
      return t;
    }).toList();
    ref.read(appPreferencesProvider).saveCustomTasbihs(state);
  }

  void deleteTasbih(String id) {
    state = state.where((t) => t.id != id).toList();
    if (state.isEmpty) {
      addTasbih('My Tasbih', 33); // Always have at least one
    } else {
      ref.read(appPreferencesProvider).saveCustomTasbihs(state);
    }
  }

  void increment(String id) {
    final tasbih = state.firstWhere((t) => t.id == id);
    updateTasbih(id, count: tasbih.count + 1);
  }

  void reset(String id) {
    updateTasbih(id, count: 0);
  }
}
