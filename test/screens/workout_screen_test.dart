import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:app_academia/models/exercicio.dart';
import 'package:app_academia/providers/firestore_provider.dart';
import 'package:app_academia/providers/tts_provider.dart';
import 'package:app_academia/screens/workout/workout_screen.dart';
import 'package:app_academia/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildRouterApp(GoRouter router) {
    return ProviderScope(
      overrides: [
        exerciciosProvider.overrideWith((ref) => Stream.value(const [])),
        readScreenProvider.overrideWith((ref, text) => () {}),
      ],
      child: MaterialApp.router(
        theme: AppTheme.theme,
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'Exibe somente exercícios ao ar livre na rota de treinos na rua e sincroniza categoria',
    (WidgetTester tester) async {
      final lidos = <String>[];
      final exercicioAoArLivre = Exercicio(
        id: 'ao-ar-livre',
        nome: 'Caminhada na Praça',
        descricao: 'Caminhada em terreno plano.',
        midia: '',
        categoria: Categoria(nome: 'NaRua', icone: 'park'),
        tipo: Tipo(nome: 'Cardio', icone: 'directions_run'),
        intensidade: 3,
      );
      final exercicioEmCasa = Exercicio(
        id: 'em-casa',
        nome: 'Caminhada em Esteira',
        descricao: 'Caminhada em ambiente interno.',
        midia: '',
        categoria: Categoria(nome: 'Coracao', icone: 'favorite'),
        tipo: Tipo(nome: 'Cardio', icone: 'directions_run'),
        intensidade: 3,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exerciciosProvider.overrideWith(
              (ref) => Stream.value([exercicioAoArLivre, exercicioEmCasa]),
            ),
            readScreenProvider.overrideWith(
              (ref, text) =>
                  () => lidos.add(text),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.theme,
            home: const WorkoutScreen(category: 'NaRua'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Ao Ar Livre'), findsOneWidget);
      expect(find.text('Caminhada na Praça'), findsOneWidget);
      expect(find.text('Caminhada em Esteira'), findsNothing);
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.byIcon(Icons.fitness_center), findsNothing);

      await tester.tap(find.byTooltip('Ler tela'));
      await tester.pump();
      expect(lidos.single, contains('Exercícios ao ar livre.'));

      // Verifica didUpdateWidget ao alternar category para null (Treinos em Casa)
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exerciciosProvider.overrideWith(
              (ref) => Stream.value([exercicioAoArLivre, exercicioEmCasa]),
            ),
            readScreenProvider.overrideWith(
              (ref, text) =>
                  () => lidos.add(text),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.theme,
            home: const WorkoutScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Coração'), findsOneWidget);
      expect(find.text('Caminhada em Esteira'), findsOneWidget);
      expect(find.text('Caminhada na Praça'), findsNothing);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.fitness_center), findsOneWidget);
    },
  );

  testWidgets(
    'Abas de categoria usam tokens semanticos do colorScheme no Modo Alto Contraste',
    (WidgetTester tester) async {
      final highContrastScheme = AppTheme.highContrastTheme.colorScheme;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exerciciosProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp(
            theme: AppTheme.highContrastTheme,
            home: const WorkoutScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final heartTabFinder = find.ancestor(
        of: find.byIcon(Icons.favorite),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              (widget.decoration as BoxDecoration?)?.borderRadius ==
                  BorderRadius.circular(16),
        ),
      );
      final muscleTabFinder = find.ancestor(
        of: find.byIcon(Icons.fitness_center),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              (widget.decoration as BoxDecoration?)?.borderRadius ==
                  BorderRadius.circular(16),
        ),
      );

      final heartContainer = tester.widget<Container>(heartTabFinder);
      final muscleContainer = tester.widget<Container>(muscleTabFinder);

      final heartDecoration = heartContainer.decoration as BoxDecoration?;
      final muscleDecoration = muscleContainer.decoration as BoxDecoration?;

      expect(
        heartDecoration?.color,
        equals(highContrastScheme.surfaceContainerHighest),
      );
      expect(
        muscleDecoration?.color,
        equals(highContrastScheme.surfaceContainerLow),
      );
      expect(heartDecoration?.border, isNotNull);
      expect(muscleDecoration?.border, isNull);

      // Alterna para a aba Musculo e verifica atualizacao dos tokens
      await tester.tap(find.byIcon(Icons.fitness_center));
      await tester.pumpAndSettle();

      final updatedHeartDecoration =
          tester.widget<Container>(heartTabFinder).decoration
              as BoxDecoration?;
      final updatedMuscleDecoration =
          tester.widget<Container>(muscleTabFinder).decoration
              as BoxDecoration?;

      expect(
        updatedHeartDecoration?.color,
        equals(highContrastScheme.surfaceContainerLow),
      );
      expect(
        updatedMuscleDecoration?.color,
        equals(highContrastScheme.surfaceContainerHighest),
      );
      expect(updatedHeartDecoration?.border, isNull);
      expect(updatedMuscleDecoration?.border, isNotNull);
    },
  );

  testWidgets(
    'Exibe mensagem amigavel e registra erro via debugPrint sem expor excecao crua',
    (WidgetTester tester) async {
      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) {
          logs.add(message);
        }
      };

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              exerciciosProvider.overrideWith(
                (ref) => Stream.error(
                  Exception('FirebaseException: PERMISSION_DENIED'),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.highContrastTheme,
              home: const WorkoutScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Nenhuma excecao crua visivel na UI
        expect(find.textContaining('FirebaseException'), findsNothing);
        expect(find.textContaining('PERMISSION_DENIED'), findsNothing);
        expect(find.textContaining('Erro:'), findsNothing);

        // Mensagem amigavel visivel e acessivel
        final friendlyFinder = find.text(
          'Não foi possível carregar os exercícios no momento. Por favor, tente novamente mais tarde.',
        );
        expect(friendlyFinder, findsOneWidget);

        final friendlyText = tester.widget<Text>(friendlyFinder);
        expect(friendlyText.style?.fontSize, greaterThanOrEqualTo(18));

        // Erro tecnico registrado no debugPrint
        expect(
          logs.any((log) => log.contains('PERMISSION_DENIED')),
          isTrue,
        );
      } finally {
        debugPrint = originalDebugPrint;
      }
    },
  );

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

      await tester.pumpWidget(buildRouterApp(router));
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

      await tester.pumpWidget(buildRouterApp(router));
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
