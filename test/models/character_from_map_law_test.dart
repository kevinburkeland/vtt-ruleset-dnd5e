import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

typedef CharacterMapReader = Character Function(Map<String, dynamic> map);

Character _buildFullCharacter(math.Random rng, int seed) {
  const allLanguages = ['Common', 'Elvish', 'Dwarvish', 'Draconic', 'Sylvan'];
  const allTools = ['Thieves\' Tools', 'Smith\'s Tools', 'Herbalism Kit'];
  final langCount = 1 + rng.nextInt(3);
  final langs = <String>[
    for (var i = 0; i < langCount; i++) allLanguages[(seed + i) % allLanguages.length],
  ];
  final speed = 25 + rng.nextInt(4) * 5;
  final edition = rng.nextBool() ? RulesetEdition.v2024 : RulesetEdition.v2014;
  final version =
      edition == RulesetEdition.v2024 ? RulesetVersion.v2024 : RulesetVersion.v2014;

  return Character(
    id: EntityId(slug: 'char_$seed', ruleset: version),
    name: 'Hero $seed',
    speciesRef: EntityReference(
      refType: EntityType.species,
      slug: 'elf',
      displayName: 'Elf',
    ),
    backgroundRef: EntityReference(
      refType: EntityType.background,
      slug: 'sage',
      displayName: 'Sage',
    ),
    progression: CharacterProgression(
      classes: [
        ClassLevelProgression(
          classRef: EntityReference(
            refType: EntityType.classDefinition,
            slug: 'wizard',
            displayName: 'Wizard',
          ),
          level: 1 + rng.nextInt(5),
        ),
      ],
    ),
    baseScores: AbilityScores(
      strength: 8 + rng.nextInt(8),
      dexterity: 8 + rng.nextInt(8),
      constitution: 8 + rng.nextInt(8),
      intelligence: 10 + rng.nextInt(8),
      wisdom: 8 + rng.nextInt(8),
      charisma: 8 + rng.nextInt(8),
    ),
    bonusScores: const AbilityScores(
      strength: 0,
      dexterity: 1,
      constitution: 0,
      intelligence: 2,
      wisdom: 0,
      charisma: 0,
    ),
    toolProficiencies: [allTools[seed % allTools.length]],
    languages: langs,
    baseSpeedFeet: speed,
    rulesEdition: edition,
    customProperties: {'note': 'seed-$seed'},
  );
}

String? _checkCharacterFromMapLaw(CharacterMapReader reader) {
  final rng = math.Random(20261203);

  for (var i = 0; i < 200; i++) {
    final seed = 1000 + i;
    final original = _buildFullCharacter(rng, seed);
    final fullMap = Map<String, dynamic>.from(original.toMap());
    // Ensure both speed keys are present initially so random subset removal covers both.
    fullMap['baseSpeedFeet'] = original.baseSpeedFeet;
    fullMap['baseSpeed'] = original.baseSpeedFeet;

    final removeLanguages = rng.nextBool();
    final removeBaseSpeedFeet = rng.nextBool();
    final removeBaseSpeed = rng.nextBool();

    final inputMap = Map<String, dynamic>.from(fullMap);
    if (removeLanguages) inputMap.remove('languages');
    if (removeBaseSpeedFeet) inputMap.remove('baseSpeedFeet');
    if (removeBaseSpeed) inputMap.remove('baseSpeed');

    final parsed = reader(inputMap);
    final parsedMap = parsed.toMap();

    final expectedLanguages =
        removeLanguages ? const <String>[] : original.languages;
    if (parsed.languages.length != expectedLanguages.length ||
        !_listEquals(parsed.languages, expectedLanguages)) {
      return 'seed=$seed field=languages expected=$expectedLanguages actual=${parsed.languages}';
    }

    final expectedSpeed = (removeBaseSpeedFeet && removeBaseSpeed)
        ? null
        : original.baseSpeedFeet;
    if (parsed.baseSpeedFeet != expectedSpeed) {
      return 'seed=$seed field=baseSpeedFeet expected=$expectedSpeed actual=${parsed.baseSpeedFeet}';
    }

    // Compare every other field through toMap
    final baselineMap = Map<String, dynamic>.from(original.toMap());
    baselineMap.remove('languages');
    baselineMap.remove('baseSpeedFeet');
    baselineMap.remove('baseSpeed');
    final actualOtherMap = Map<String, dynamic>.from(parsedMap);
    actualOtherMap.remove('languages');
    actualOtherMap.remove('baseSpeedFeet');
    actualOtherMap.remove('baseSpeed');

    for (final key in {...baselineMap.keys, ...actualOtherMap.keys}) {
      if (!_deepEquals(baselineMap[key], actualOtherMap[key])) {
        return 'seed=$seed field=$key expected=${baselineMap[key]} actual=${actualOtherMap[key]}';
      }
    }
  }
  return null;
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _deepEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k)) return false;
      if (!_deepEquals(a[k], b[k])) return false;
    }
    return true;
  }
  return a == b;
}

void main() {
  group('Fix 4.2: Seeded law for Character.fromMap', () {
    test('200 seeded cases: missing languages reads empty, missing speed reads null, other fields equal', () {
      final failure = _checkCharacterFromMapLaw(Character.fromMap);
      expect(failure, isNull, reason: failure);
    });

    test('fixed cases: minimal id/name map, explicit empty languages, legacy baseSpeed only', () {
      final minimal = Character.fromMap({
        'id': 'min_1',
        'name': 'Minimal Hero',
      });
      expect(minimal.id.slug, equals('min_1'));
      expect(minimal.name, equals('Minimal Hero'));
      expect(minimal.languages, isEmpty);
      expect(minimal.baseSpeedFeet, isNull);

      final explicitEmpty = Character.fromMap({
        'id': 'empty_lang',
        'name': 'Silent',
        'languages': <String>[],
      });
      expect(explicitEmpty.languages, isEmpty);
      expect(explicitEmpty.baseSpeedFeet, isNull);

      final legacySpeed = Character.fromMap({
        'id': 'legacy_spd',
        'name': 'Runner',
        'baseSpeed': 35,
      });
      expect(legacySpeed.languages, isEmpty);
      expect(legacySpeed.baseSpeedFeet, equals(35));
    });

    test('control: faulty reader defaulting missing languages to Common fails naming seed, field, and both values', () {
      Character faultyReader(Map<String, dynamic> map) {
        final copy = Map<String, dynamic>.from(map);
        copy.putIfAbsent('languages', () => ['Common']);
        return Character.fromMap(copy);
      }

      final failure = _checkCharacterFromMapLaw(faultyReader);
      expect(failure, isNotNull);
      expect(failure, contains('seed='));
      expect(failure, contains('field=languages'));
      expect(failure, contains('expected=[]'));
      expect(failure, contains('actual=[Common]'));
    });
  });
}
