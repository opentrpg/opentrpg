import 'package:material_ui/material_ui.dart';

class CardLink extends StatelessWidget {
  const CardLink({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: TextButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label)),
  );
}
