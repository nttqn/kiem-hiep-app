import 'dart:math' as math;

import 'hero.dart';
import 'pets.dart';

/// Linh thú tiến hóa (1.30.0): a spirit beast at its level cap goes up a
/// stage for Linh Nguyên and gold: a new name, ten more levels, and a
/// thần thông (see [PetPower]) it uses in battle by itself, stronger at the
/// second stage.
///
/// Linh Nguyên drop out in the field from monsters of [petSoulMobLevel] and
/// up (rarely; bosses and tinh anh always) and from cleared bí cảnh.
const petEvolveSouls = [60, 200];
const petEvolveGold = [3000000, 10000000];
const int petSoulMobLevel = 40;
const double petSoulChance = 0.003;
const int petSoulRealm = 5;

enum PetEvolveBlock { notOwned, maxed, level, souls, gold }

extension PetEvolve on HeroData {
  int petStage(String id) => (petStages[id] ?? 0).clamp(0, maxPetStage);

  int petCap(String id) => petLevelCap(petStage(id));

  /// Why [p] cannot evolve now, or null when it can.
  PetEvolveBlock? petEvolveBlock(PetDef p) {
    if (!ownsPet(p.id)) return PetEvolveBlock.notOwned;
    final s = petStage(p.id);
    if (s >= maxPetStage) return PetEvolveBlock.maxed;
    if (petLevels[p.id]! < petLevelCap(s)) return PetEvolveBlock.level;
    if (petSouls < petEvolveSouls[s]) return PetEvolveBlock.souls;
    if (gold < petEvolveGold[s]) return PetEvolveBlock.gold;
    return null;
  }

  bool evolvePet(PetDef p) {
    if (petEvolveBlock(p) != null) return false;
    final s = petStage(p.id);
    petSouls -= petEvolveSouls[s];
    gold -= petEvolveGold[s];
    petStages[p.id] = s + 1;
    recompute();
    return true;
  }

  /// Linh Nguyên off a felled field monster; how many.
  int rollPetSoul(int mobLevel, bool big, math.Random rng) {
    if (mobLevel < petSoulMobLevel) return 0;
    final n = big ? 1 : (rng.nextDouble() < petSoulChance ? 1 : 0);
    petSouls += n;
    return n;
  }
}
