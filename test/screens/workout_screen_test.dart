import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:app_academia/providers/firestore_provider.dart';
import 'package:app_academia/providers/tts_provider.dart';
import 'package:app_academia/screens/workout/workout_screen.dart';

void main() {
  Widget buildApp(GoRouter router) {
    return ProviderScope(
      overrides: [
        exerciciosProvider.overrideWith((ref) => Stream.value(const [])),
        readScreenProvider.overrideWith((ref, text) => () {}),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  testWidgets(
    'botão voltar da WorkoutScreen retorna para /home quando aberta via context.go',
    (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => Scaffold(
              body: ElevatedButton(
                onPressed: () => context.go('/workout'),
                child: const Text('Ir para Treinos em Casa'),
              ),
            ),
          ),
          GoRoute(
            path: '/workout',
            builder: (context, state) => const WorkoutScreen(),
          ),
        ],
      );

      await tester.pumpWidget(buildApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ir para Treinos em Casa'));
      await tester.pumpAndSettle();

      expect(find.byType(WorkoutScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();

      expect(find.text('Ir para Treinos em Casa'), findsOneWidget);
      expect(find.byType(WorkoutScreen), findsNothing);
    },
  );

  testWidgets(
    'botão voltar da WorkoutScreen faz pop quando aberta via context.push',
    (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => Scaffold(
              body: ElevatedButton(
                onPressed: () => context.push('/workout'),
                child: const Text('Empilhar Treinos em Casa'),
              ),
            ),
          ),
          GoRoute(
            path: '/workout',
            builder: (context, state) => const WorkoutScreen(),
          ),
        ],
      );

      await tester.pumpWidget(buildApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Empilhar Treinos em Casa'));
      await tester.pumpAndSettle();

      expect(find.byType(WorkoutScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();

      expect(find.text('Empilhar Treinos em Casa'), findsOneWidget);
      expect(find.byType(WorkoutScreen), findsNothing);
    },
  );
}

