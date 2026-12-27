import 'package:material_ui/material_ui.dart';

/// The third tab behind the pill nav, deliberately left empty.
///
/// The body is blank so the tab exists and switches without a layout jump;
/// give it a screen when there is one to show.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.expand());
  }
}
