import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' as hooks;
import 'package:flutter_redux/flutter_redux.dart';
import 'package:redux/redux.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      debugShowMaterialGrid: false,
      home: HomePage(),
    );
  }
}

enum ItemFilter { all, longTexts, shortTexts }

@immutable
class State {
  final Iterable<String> items;
  final ItemFilter filter;

  const State({required this.items, required this.filter});

  Iterable<String> get filteredItems {
    switch (filter) {
      case ItemFilter.all:
        return items;
      case ItemFilter.longTexts:
        return items.where((item) => item.length >= 10);
      case ItemFilter.shortTexts:
        return items.where((item) => item.length <= 3);
    }
  }
}

@immutable
abstract class Action {
  const Action();
}

// the reason behind creating this class is to categorize the type of action of AddItemAction and RemoveItemAction.
// Since both of them have the same need to hold on to a String, the super class will do this job for them
// This isn't really needed but it's a good practice, making the code really easier to other developers understand the code
@immutable
abstract class ItemAction extends Action {
  final String item;

  const ItemAction(this.item);
}

@immutable
class AddItemAction extends ItemAction {
  const AddItemAction(String item) : super(item);
}

@immutable
class RemoveItemAction extends ItemAction {
  const RemoveItemAction(String item) : super(item);
}

@immutable
class ChangeFilterTypeAction extends Action {
  final ItemFilter filter;

  const ChangeFilterTypeAction(this.filter);
}

Iterable<String> addItemReducer(
  Iterable<String> previousItems,
  AddItemAction action,
) => previousItems + action.item;

Iterable<String> removeItemReducer(
  Iterable<String> previousItems,
  RemoveItemAction action,
) => previousItems - action.item;

Reducer<Iterable<String>> itemsReducer =
    combineReducers<Iterable<String>>([
      TypedReducer<Iterable<String>, AddItemAction>(
        addItemReducer,
      ),
      TypedReducer<Iterable<String>, RemoveItemAction>(
        removeItemReducer,
      ),
    ]);

// Dúvida: Por que esse Reducer usa a classe State como estado e tanto quanto o addItemReducer quanto o removeItemReducer usam Iterable<String> como estado?
ItemFilter itemFilterReducer(
  State oldState,
  Action action,
) {
  if (action is ChangeFilterTypeAction) {
    return action.filter;
  } else {
    return oldState.filter;
  }
}

State appStateReducer(State oldState, action) => State(
  items: itemsReducer(oldState.items, action),
  filter: itemFilterReducer(oldState, action),
);

class HomePage extends hooks.HookWidget {
  HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textController = hooks.useTextEditingController();

    final store = Store(
      appStateReducer,
      initialState: const State(
        items: [],
        filter: ItemFilter.all,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Home Page')),
      body: StoreProvider(
        store: store,
        child: Column(
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    store.dispatch(
                      const ChangeFilterTypeAction(
                        ItemFilter.all,
                      ),
                    );
                  },
                  child: const Text('All'),
                ),
                TextButton(
                  onPressed: () {
                    store.dispatch(
                      const ChangeFilterTypeAction(
                        ItemFilter.shortTexts,
                      ),
                    );
                  },
                  child: const Text('Short items'),
                ),
                TextButton(
                  onPressed: () {
                    store.dispatch(
                      const ChangeFilterTypeAction(
                        ItemFilter.longTexts,
                      ),
                    );
                  },
                  child: const Text('Long items'),
                ),
              ], //
            ),

            TextField(controller: textController),

            Row(
              children: [
                TextButton(
                  onPressed: () {
                    final text = textController.text;
                    store.dispatch(AddItemAction(text));
                    textController.clear();
                  },
                  child: Text('Add'),
                ),
                TextButton(
                  onPressed: () {
                    final text = textController.text;
                    store.dispatch(RemoveItemAction(text));
                    textController.clear();
                  },
                  child: Text('Remove'),
                ),
              ],
            ),

            StoreConnector<State, Iterable<String>>(
              converter: (store) =>
                  store.state.filteredItems,
              builder: (context, items) {
                return Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items.elementAt(index);
                      return ListTile(title: Text(item));
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

extension AddRemoveItems<T> on Iterable<T> {
  Iterable<T> operator +(T other) => followedBy([other]);

  Iterable<T> operator -(T other) =>
      where((element) => element != other);
}
