import 'package:material_ui/material_ui.dart';
import '../../legal/legal_texts.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class LegalPage extends StatelessWidget {
  final LegalDoc doc;
  const LegalPage({super.key, required this.doc});
  @override
  Widget build(BuildContext context) => Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'), Expanded(child: Text(doc.title, style: T.h2(context)))])),
    Expanded(child: Scrollbar(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Glass(child: Text(doc.summary, style: T.b(context))), const SizedBox(height: 16),
      SelectableText(doc.body.trim(), style: T.body(context).copyWith(height: 1.55)),
    ]))),
  ]))));
}
