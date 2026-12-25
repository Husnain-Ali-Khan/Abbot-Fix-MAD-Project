import 'package:abbotfix/core/theme.dart';
import 'package:abbotfix/screens/user/send_request_screen.dart';
import 'package:abbotfix/services/app_state.dart';
import 'package:abbotfix/widgets/common_widgets.dart';
import 'package:abbotfix/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Directions/Call/Chat buttons: icon above centred label',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: CenteredActionRow(
            actions: [
              CenteredActionButton(
                icon: Icons.directions,
                label: 'Directions',
                onPressed: () {},
              ),
              CenteredActionButton(
                icon: Icons.call,
                label: 'Call',
                onPressed: () {},
              ),
              CenteredActionButton(
                icon: Icons.chat,
                label: 'Chat',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );

    for (final label in ['Directions', 'Call', 'Chat']) {
      expect(find.text(label), findsOneWidget);
    }
    // Icon sits above its label and both share the same centre x.
    final iconCentre = tester.getCenter(find.byIcon(Icons.directions));
    final labelCentre = tester.getCenter(find.text('Directions'));
    expect(iconCentre.dy, lessThan(labelCentre.dy));
    expect((iconCentre.dx - labelCentre.dx).abs(), lessThan(1));
    // All three buttons have equal height.
    final heights = tester
        .widgetList(find.byType(CenteredActionButton))
        .map((w) => tester.getSize(find.byWidget(w)).height)
        .toSet();
    expect(heights.length, 1);
  });

  test('Simulate button style can never be white-on-white', () {
    final style = demoSimulateButtonStyle;
    expect(style.backgroundColor!.resolve({}), AppTheme.accent);
    expect(style.foregroundColor!.resolve({}), AppTheme.ink);
    expect(style.foregroundColor!.resolve({}), isNot(Colors.white));
    expect(
      style.foregroundColor!.resolve({WidgetState.disabled}),
      AppTheme.ink,
    );
  });

  testWidgets('badge legend explains Online / Available / Busy / Offline',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BadgeLegend())),
    );
    expect(find.textContaining('Online'), findsWidgets);
    expect(find.textContaining('Available'), findsWidgets);
    expect(find.textContaining('Busy'), findsOneWidget);
    expect(find.textContaining('Offline'), findsOneWidget);
    expect(
      find.textContaining('Can receive your request'),
      findsOneWidget,
    );
  });

  testWidgets('Send Request auto-detects location, no required address',
      (tester) async {
    final state = AppState();
    final provider = state.providers.first;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: SendRequestScreen(providerUid: provider.uid),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Your location (automatic)'), findsOneWidget);
    // Old required typed-address field is gone; landmark is optional.
    expect(find.text('Your address / area'), findsNothing);
    expect(find.text('House / landmark (optional)'), findsOneWidget);
  });
}
