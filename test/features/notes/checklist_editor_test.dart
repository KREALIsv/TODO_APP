import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:todos_app/features/notes/domain/checklist_item.dart';
import 'package:todos_app/features/notes/presentation/widgets/checklist_editor.dart';
import 'package:todos_app/global/themes/tokens.dart';
import 'package:todos_app/global/widgets/outlined_add_chip.dart';

void main() {
  testWidgets('ChecklistEditor shows add button when no checklist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: null,
            items: const [],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    expect(find.text('Checklist'), findsOneWidget);
    expect(find.text('Añadir checklist'), findsOneWidget);
  });

  testWidgets('ChecklistEditor shows items and progress when checklist exists', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: 'Paso 1', completed: true),
              ChecklistItem(id: '2', title: 'Paso 2', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    expect(find.text('Mi lista'), findsOneWidget);
    expect(find.text('Paso 1'), findsOneWidget);
    expect(find.text('Paso 2'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Añade un elemento'), findsOneWidget);
  });

  testWidgets('tapping Añadir checklist opens anchored popover', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: null,
            items: const [],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Añadir checklist'));
    await tester.pumpAndSettle();

    expect(find.text('Añadir checklist'), findsNWidgets(2));
    expect(find.text('Título'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('add checklist popover anchors below button within viewport', (
    WidgetTester tester,
  ) async {
    const viewport = Size(360, 640);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: viewport),
          child: Scaffold(
            body: ChecklistEditor(
              title: null,
              items: const [],
              onChanged: ({required title, required items}) {},
            ),
          ),
        ),
      ),
    );

    final buttonFinder = find.byType(OutlinedAddChip);
    await tester.tap(buttonFinder);
    await tester.pumpAndSettle();

    final buttonRect = tester.getRect(buttonFinder);
    final popoverRect = tester.getRect(
      find.ancestor(
        of: find.text('Título'),
        matching: find.byType(Material),
      ),
    );

    expect(popoverRect.top, greaterThan(buttonRect.bottom));
    expect(popoverRect.left, greaterThanOrEqualTo(16));
    expect(popoverRect.right, lessThanOrEqualTo(viewport.width - 16));
    expect(
      (popoverRect.left - buttonRect.left).abs(),
      lessThan(24),
      reason: 'popover should align with the add button',
    );
  });

  testWidgets('cannot add another element while a draft row is empty', (
    WidgetTester tester,
  ) async {
    var checklistItems = const <ChecklistItem>[
      ChecklistItem(id: '1', title: 'Paso 1', completed: false),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ChecklistEditor(
                title: 'Mi lista',
                items: checklistItems,
                onChanged: ({required title, required items}) {
                  setState(() => checklistItems = items);
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Añade un elemento'));
    await tester.pumpAndSettle();

    expect(checklistItems.length, 2);
    expect(checklistItems.last.title, '');

    await tester.tap(find.text('Añade un elemento'));
    await tester.pumpAndSettle();

    expect(checklistItems.length, 2);
  });

  testWidgets('draft row shows editing highlight until text is committed', (
    WidgetTester tester,
  ) async {
    var checklistItems = const <ChecklistItem>[
      ChecklistItem(id: '1', title: '', completed: false),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ChecklistEditor(
                title: 'Mi lista',
                items: checklistItems,
                onChanged: ({required title, required items}) {
                  setState(() => checklistItems = items);
                },
              );
            },
          ),
        ),
      ),
    );

    final draftRow = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.byType(TextField),
        matching: find.byType(AnimatedContainer),
      ).first,
    );
    expect(draftRow.decoration, isNotNull);
    final decoration = draftRow.decoration! as BoxDecoration;
    expect(decoration.border, isNotNull);

    await tester.enterText(find.byType(TextField), 'Nuevo paso');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final committedRow = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.byType(TextField),
        matching: find.byType(AnimatedContainer),
      ).first,
    );
    final committedDecoration = committedRow.decoration! as BoxDecoration;
    expect(committedDecoration.border, isNull);
  });

  testWidgets('checklist item TextField uses ≥16px to avoid Safari zoom', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: 'Paso 1', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.fontSize, greaterThanOrEqualTo(16));
  });

  testWidgets('draft row and add chip keep ThemeTokens.padding gap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: '', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    final draftRow = tester.getRect(
      find.ancestor(
        of: find.byType(TextField),
        matching: find.byType(AnimatedContainer),
      ).first,
    );
    final addChip = tester.getRect(find.byType(OutlinedAddChip));
    final gap = addChip.top - draftRow.bottom;
    expect(
      gap,
      greaterThanOrEqualTo(ThemeTokens.padding),
      reason:
          'draft card must leave ≥ ${ThemeTokens.padding}px '
          'before «Añade un elemento»',
    );
  });

  testWidgets('filled items keep ThemeTokens.padding between rows', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: 'Paso 1', completed: false),
              ChecklistItem(id: '2', title: 'Paso 2', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    final rows = find.byType(AnimatedContainer);
    expect(rows, findsNWidgets(2));
    final first = tester.getRect(rows.at(0));
    final second = tester.getRect(rows.at(1));
    expect(second.top - first.bottom, greaterThanOrEqualTo(ThemeTokens.padding));
  });

  testWidgets('delete item control exposes ≥44×44 touch target', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: 'Paso 1', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    final deleteButton = find.byTooltip('Eliminar elemento');
    expect(deleteButton, findsOneWidget);
    final size = tester.getSize(deleteButton);
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('adding a draft autofocuses the new item for typing', (
    WidgetTester tester,
  ) async {
    var checklistItems = const <ChecklistItem>[
      ChecklistItem(id: '1', title: 'Paso 1', completed: false),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ChecklistEditor(
                title: 'Mi lista',
                items: checklistItems,
                onChanged: ({required title, required items}) {
                  setState(() => checklistItems = items);
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Añade un elemento'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(checklistItems.length, 2);
    expect(checklistItems.last.title, '');

    final draftField = tester.widget<TextField>(find.byType(TextField).last);
    expect(draftField.focusNode?.hasFocus, isTrue);
  });

  testWidgets('empty draft items are excluded from checklist progress', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: 'Paso 1', completed: true),
              ChecklistItem(id: '2', title: '', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('1/2'), findsNothing);
    expect(find.text('0/1'), findsNothing);
  });

  testWidgets('progress row is hidden when only empty drafts exist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChecklistEditor(
            title: 'Mi lista',
            items: const [
              ChecklistItem(id: '1', title: '', completed: false),
            ],
            onChanged: ({required title, required items}) {},
          ),
        ),
      ),
    );

    expect(find.textContaining('/'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('adding first draft keeps row on-screen without forced scroll jump', (
    WidgetTester tester,
  ) async {
    const viewport = Size(390, 844);
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var checklistItems = const <ChecklistItem>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ChecklistEditor(
                    title: 'Checklist',
                    items: checklistItems,
                    onChanged: ({required title, required items}) {
                      setState(() => checklistItems = items);
                    },
                  ),
                  const SizedBox(height: 400),
                  const Text('Guardar'),
                ],
              );
            },
          ),
        ),
      ),
    );

    final listFinder = find.byType(Scrollable).first;
    final scrollBefore =
        tester.state<ScrollableState>(listFinder).position.pixels;

    await tester.tap(find.text('Añade un elemento'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(checklistItems.length, 1);
    final fieldRect = tester.getRect(find.byType(TextField));
    expect(fieldRect.left, greaterThanOrEqualTo(0));
    expect(fieldRect.right, lessThanOrEqualTo(viewport.width));
    expect(fieldRect.top, greaterThanOrEqualTo(0));
    expect(fieldRect.bottom, lessThanOrEqualTo(viewport.height));

    final scrollAfter =
        tester.state<ScrollableState>(listFinder).position.pixels;
    // Adding a draft must not fling the list away (blank screen above IME).
    expect((scrollAfter - scrollBefore).abs(), lessThan(8));
  });
}
