import 'dart:math';
import 'package:vtt_engine_core/models/generic_tabletop_primitives.dart';
import 'package:vtt_engine_core/rules/i_ruleset_module.dart';

class Dnd5e2014ExhaustionMechanic implements IExhaustionMechanic {
  const Dnd5e2014ExhaustionMechanic();

  @override
  int get maxExhaustionTiers => 6;

  @override
  int calculateRollPenalty(int tier) =>
      0; // 2014 imposes disadvantage rather than linear penalty

  @override
  int calculateSpeedPenalty(int tier, int baseSpeed) {
    if (tier >= 5) return baseSpeed;
    if (tier >= 2) return baseSpeed ~/ 2;
    return 0;
  }

  @override
  bool isFatal(int tier) => tier >= 6;

  @override
  String describeTierEffects(int tier) {
    return switch (tier) {
      1 => 'Disadvantage on ability checks',
      2 => 'Speed halved',
      3 => 'Disadvantage on attack rolls and saving throws',
      4 => 'Hit point maximum halved',
      5 => 'Speed reduced to 0',
      >= 6 => 'Death',
      _ => 'Normal state',
    };
  }
}

class Dnd5e2014ActionEconomy implements IActionEconomy {
  const Dnd5e2014ActionEconomy();

  @override
  ActionCost getConsumableUsageCost(String consumableType) {
    // 2014 RAW: Consuming a potion is a standard Action
    return ActionCost.standard;
  }

  @override
  bool canTakeAction({
    required String actionType,
    required Set<String> activeConditions,
    required ActionBudget currentBudget,
  }) {
    if (activeConditions.contains('incapacitated') ||
        activeConditions.contains('paralyzed') ||
        activeConditions.contains('petrified') ||
        activeConditions.contains('stunned') ||
        activeConditions.contains('unconscious')) {
      return false;
    }
    return switch (actionType) {
      'action' => currentBudget.actionsRemaining > 0,
      'bonus_action' => (currentBudget.customPools['bonus_actions'] ?? currentBudget.actionsRemaining) > 0,
      'reaction' => currentBudget.reactionsRemaining > 0,
      _ => true,
    };
  }
}

class Dnd5e2024ExhaustionMechanic implements IExhaustionMechanic {
  const Dnd5e2024ExhaustionMechanic();

  @override
  int get maxExhaustionTiers => 6;

  @override
  int calculateRollPenalty(int tier) => (tier.clamp(0, 6)) * 2;

  @override
  int calculateSpeedPenalty(int tier, int baseSpeed) => (tier.clamp(0, 6)) * 5;

  @override
  bool isFatal(int tier) => tier >= 6;

  @override
  String describeTierEffects(int tier) {
    if (tier <= 0) return 'Normal state';
    if (tier >= 6) return 'Exhaustion Level 6: Death';
    return 'Exhaustion Level $tier: -${tier * 2} to all D20 Tests, -${tier * 5} ft Speed';
  }
}

class Dnd5e2024ActionEconomy implements IActionEconomy {
  const Dnd5e2024ActionEconomy();

  @override
  ActionCost getConsumableUsageCost(String consumableType) {
    // 2024 Revised: Drinking or administering a potion is a Bonus Action
    return ActionCost.special;
  }

  @override
  bool canTakeAction({
    required String actionType,
    required Set<String> activeConditions,
    required ActionBudget currentBudget,
  }) {
    if (activeConditions.contains('incapacitated') ||
        activeConditions.contains('paralyzed') ||
        activeConditions.contains('petrified') ||
        activeConditions.contains('stunned') ||
        activeConditions.contains('unconscious')) {
      return false;
    }
    return switch (actionType) {
      'action' => currentBudget.actionsRemaining > 0,
      'bonus_action' => (currentBudget.customPools['bonus_actions'] ?? currentBudget.actionsRemaining) > 0,
      'reaction' => currentBudget.reactionsRemaining > 0,
      _ => true,
    };
  }
}

// ============================================================================
// Shared 5e Rest Mechanic
// ============================================================================

class Dnd5eRestMechanic implements IRestMechanic {
  const Dnd5eRestMechanic();

  @override
  RestResult resolveRest({
    required String restType,
    required EntityVitals currentVitals,
    Map<String, int> spentRecoveryResources = const {},
  }) {
    if (restType == 'short' || restType == 'shortRest') {
      return resolveShortRest(
        currentVitals: currentVitals,
        spentRecoveryResources: spentRecoveryResources,
      );
    }
    return resolveLongRest(currentVitals: currentVitals);
  }

  RestResult resolveShortRest({
    required EntityVitals currentVitals,
    required Map<String, int> spentRecoveryResources,
  }) {
    // 5e Short Rest restores HP based on spent hit dice
    final recoveredHp = spentRecoveryResources['recovered_hp'] ?? 0;
    final updatedHp =
        min(currentVitals.maxHp, currentVitals.currentHp + recoveredHp);

    return RestResult(
      vitals: currentVitals.copyWith(currentHp: updatedHp),
      restoredResources: {'hp_recovered': recoveredHp},
      summary: 'Short rest completed. Recovered $recoveredHp HP.',
    );
  }

  RestResult resolveLongRest({
    required EntityVitals currentVitals,
  }) {
    // 5e Long Rest fully restores HP and removes temporary HP
    return RestResult(
      vitals: currentVitals.copyWith(
        currentHp: currentVitals.maxHp,
        temporaryHp: 0,
        isDowned: false,
      ),
      summary: 'Long rest completed. HP fully restored.',
    );
  }
}
