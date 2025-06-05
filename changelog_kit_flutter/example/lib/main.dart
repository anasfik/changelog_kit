import 'package:changelog_kit_flutter/changelog_kit_flutter.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeLogFlutter(
      endpoint: "https://api.mockaron.com/mock/r977y0y7q6/changelog/latest",
      enableMarkdownParser: true,
      child: MaterialApp(
        title: 'Material App',
        home: Builder(builder: (context) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Screen 1'),
            ),
            body: Column(
              children: [
                Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => Scaffold(
                            appBar: AppBar(
                              title: const Text('Screen 2'),
                            ),
                            body: Center(
                              child: ElevatedButton(
                                onPressed: () {},
                                child: const Text(
                                  'manually check for changelog updates',
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('go to other screen'),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
