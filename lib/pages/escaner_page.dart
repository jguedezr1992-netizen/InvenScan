import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class EscanerPage extends StatefulWidget {
  const EscanerPage({super.key});

  @override
  State<EscanerPage> createState() => _EscanerPageState();
}

class _EscanerPageState extends State<EscanerPage> {
  bool _leido = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escáner')),
      body: MobileScanner(
        onDetect: (captura) {
          if (_leido) return;
          final codigo = captura.barcodes.firstOrNull?.rawValue;
          if (codigo != null) {
            _leido = true;
            Navigator.pop(context, codigo);
          }
        },
      ),
    );
  }
}