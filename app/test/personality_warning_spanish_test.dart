import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:opentrpg_dnd5e/characters/data/character_wizard_controller.dart';

const _tail = '. Puedes completarla más tarde en la hoja.';

void main() {
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(binding.platformDispatcher.clearLocalesTestValue);
  });

  test('the Spanish notice agrees in number with what is missing', () {
    expect(
      const WizardState().personalityWarning,
      'Personalidad incompleta: faltan los rasgos, el ideal, el vínculo y el defecto$_tail',
    );
    const flawOnly = WizardState(
      personality: {
        PersonalityKind.traits: ['Calm', 'Curious'],
        PersonalityKind.ideal: ['Charity'],
        PersonalityKind.bond: ['My temple'],
      },
    );
    expect(flawOnly.personalityWarning, 'Personalidad incompleta: falta el defecto$_tail');
    const traitsOnly = WizardState(
      personality: {
        PersonalityKind.ideal: ['Charity'],
        PersonalityKind.bond: ['My temple'],
        PersonalityKind.flaw: ['Pride'],
      },
    );
    expect(traitsOnly.personalityWarning, 'Personalidad incompleta: faltan los rasgos$_tail');
    const oneTrait = WizardState(
      personality: {
        PersonalityKind.traits: ['Calm'],
        PersonalityKind.ideal: ['Charity'],
        PersonalityKind.bond: ['My temple'],
        PersonalityKind.flaw: ['Pride'],
      },
    );
    expect(oneTrait.personalityWarning, 'Personalidad incompleta: falta un rasgo$_tail');
  });

  test('the English notice keeps its wording', () {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.localesTestValue = const [Locale('en')];
    expect(
      const WizardState().personalityWarning,
      'Incomplete personality: the traits, the ideal, the bond and the flaw missing. '
      'You can complete it later on the sheet.',
    );
  });
}
