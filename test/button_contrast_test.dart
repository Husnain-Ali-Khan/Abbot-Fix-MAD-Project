import 'package:abbotfix/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression test: no button/chip may render white text on a
/// white (or near-white) background in any state.
void main() {
  final theme = AppTheme.light();

  test('elevated button label is visible enabled and disabled', () {
    final style = theme.elevatedButtonTheme.style!;
    expect(style.foregroundColor!.resolve({}), Colors.white);
    expect(style.backgroundColor!.resolve({}), AppTheme.primary);

    final disabledFg = style.foregroundColor!.resolve({WidgetState.disabled});
    final disabledBg = style.backgroundColor!.resolve({WidgetState.disabled});
    expect(disabledFg, isNot(Colors.white));
    expect(disabledFg, isNot(disabledBg));
  });

  test('outlined and text buttons use dark text on light surfaces', () {
    final outlined = theme.outlinedButtonTheme.style!;
    expect(outlined.backgroundColor!.resolve({}), Colors.white);
    expect(outlined.foregroundColor!.resolve({}), AppTheme.primaryDark);
    expect(
      outlined.foregroundColor!.resolve({WidgetState.disabled}),
      isNot(Colors.white),
    );

    final text = theme.textButtonTheme.style!;
    expect(text.foregroundColor!.resolve({}), AppTheme.primaryDark);
    expect(
      text.foregroundColor!.resolve({WidgetState.disabled}),
      isNot(Colors.white),
    );
  });

  test('chips: dark on white unselected, white on emerald selected', () {
    final chip = theme.chipTheme;
    expect(chip.backgroundColor, Colors.white);
    expect(chip.labelStyle!.color, AppTheme.ink);
    expect(chip.selectedColor, AppTheme.primary);
    expect(chip.secondarySelectedColor, AppTheme.primary);
    expect(chip.secondaryLabelStyle!.color, Colors.white);
  });
}
