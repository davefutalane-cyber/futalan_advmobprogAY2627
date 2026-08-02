import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Starts the Flutter application and provides ThemeModel to all widgets.
void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeModel(),
      child: const MyApp(),
    ),
  );
}

// Root widget of the application.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Builds the MaterialApp and applies the selected theme.
  @override
  Widget build(BuildContext context) {
    final themeModel = Provider.of<ThemeModel>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ephemeral and App State',
      theme: themeModel.isDark ? ThemeData.dark() : ThemeData.light(),
      home: const CounterScreen(),
    );
  }
}

// Manages the app-wide theme state.
class ThemeModel with ChangeNotifier {
  bool _isDark = false;

  // Returns true if dark mode is enabled.
  bool get isDark => _isDark;

  // Switches the app theme between light and dark mode.
  void toggleTheme() {
    _isDark = !_isDark;
    notifyListeners();
  }
}

// First screen: counter using ephemeral state.
class CounterScreen extends StatefulWidget {
  const CounterScreen({super.key});

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

// Stores and updates the local counter value.
class _CounterScreenState extends State<CounterScreen> {
  int _counter = 0;

  // Increases the counter using setState.
  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  // Builds the counter screen.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Counter Screen'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ThemeScreen()),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            const SizedBox(height: 10),
            Text('$_counter', style: const TextStyle(fontSize: 40)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Second screen: theme switch using app state.
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  // Builds the theme switch screen.
  @override
  Widget build(BuildContext context) {
    final themeModel = Provider.of<ThemeModel>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Theme Screen')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: const Text('Switch between light and dark theme'),
              secondary: Icon(
                themeModel.isDark ? Icons.dark_mode : Icons.light_mode,
              ),
              value: themeModel.isDark,
              onChanged: (_) => themeModel.toggleTheme(),
            ),
          ],
        ),
      ),
    );
  }
}
