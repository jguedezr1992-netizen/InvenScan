import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../data/conteo_repository.dart';
import '../models/conteo.dart';
import 'escaner_page.dart';

class ConteoPage extends StatefulWidget {
  const ConteoPage({super.key});

  @override
  State<ConteoPage> createState() => _ConteoPageState();
}

class _ConteoPageState extends State<ConteoPage> {
  final _repo = ConteoRepository();
  final _upc = TextEditingController();
  final _uid = FirebaseAuth.instance.currentUser!.uid;

  void _aviso(String texto) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _registrar(String upc) async {
    final articulo = await _repo.buscarArticulo(upc.trim());
    if (!mounted) return;
    if (articulo == null) {
      _aviso('UPC no encontrado en el catálogo');
      return;
    }
    final modelo = articulo['nombre'].toString();
    final talla = (articulo['talla'] ?? 'Única').toString();
    _repo.registrarEscaneo(uid: _uid, modelo: modelo, talla: talla);
    _upc.clear();
    _aviso('Registrado: $modelo talla $talla');
  }

  Future<void> _escanear() async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const EscanerPage()),
    );
    if (codigo != null) _registrar(codigo);
  }

  void _sumar(Conteo c) => _repo.actualizarCantidad(c.id, c.cantidad + 1);

  void _restar(Conteo c) {
    if (c.cantidad <= 0) {
      _aviso('La cantidad no puede ser negativa');
      return;
    }
    _repo.actualizarCantidad(c.id, c.cantidad - 1);
  }

  Future<void> _borrar(Conteo c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar conteo'),
        content: Text('¿Borrar ${c.modelo} talla ${c.talla}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (ok == true) _repo.eliminar(c.id);
  }

  Future<void> _diagnostico() async {
    final texto = await _repo.diagnostico();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Diagnóstico'),
        content: SingleChildScrollView(child: Text(texto)),
      ),
    );
  }

  @override
  void dispose() {
    _upc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('InvenScan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report),
            tooltip: 'Diagnóstico',
            onPressed: _diagnostico,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _escanear,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Escanear'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _upc,
                    decoration: const InputDecoration(
                        labelText: 'UPC (búsqueda manual)',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  tooltip: 'Agregar',
                  onPressed: () {
                    if (_upc.text.trim().isNotEmpty) _registrar(_upc.text);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Conteo>>(
              stream: _repo.leerPorUsuario(_uid),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final lista = snap.data!;
                if (lista.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aún no hay conteos.\nEscanea una prenda o escribe un UPC.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final porModelo = <String, List<Conteo>>{};
                for (final c in lista) {
                  porModelo.putIfAbsent(c.modelo, () => []).add(c);
                }
                final total = lista.fold<int>(0, (s, c) => s + c.cantidad);
                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          for (final e in porModelo.entries) ...[
                            Padding(
                              padding:
                              const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                e.key,
                                style:
                                Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            for (final c in e.value)
                              ListTile(
                                title: Text('Talla ${c.talla}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove),
                                      onPressed: () => _restar(c),
                                    ),
                                    Text(
                                      '${c.cantidad}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add),
                                      onPressed: () => _sumar(c),
                                    ),
                                    IconButton(
                                      icon:
                                      const Icon(Icons.delete_outline),
                                      onPressed: () => _borrar(c),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('Total: $total piezas'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}