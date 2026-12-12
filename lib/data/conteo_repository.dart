import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/conteo.dart';

class ConteoRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('conteos');

  // Crear
  Future<void> crear(Conteo c) => _col.doc(c.id).set(c.toMap());

  // Crear o sumar uno al escanear (crea el conteo si no existe)
  Future<void> registrarEscaneo({
    required String uid,
    required String modelo,
    required String talla,
  }) {
    final id = '${uid}_${modelo}_$talla'.replaceAll('/', '-');
    return _col.doc(id).set({
      'id': id,
      'modelo': modelo,
      'talla': talla,
      'usuarioId': uid,
      'cantidad': FieldValue.increment(1),
      'fecha': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Leer: conteos de un usuario, ordenados por modelo
  Stream<List<Conteo>> leerPorUsuario(String uid) => _col
      .where('usuarioId', isEqualTo: uid)
      .snapshots()
      .map((s) {
    final lista = s.docs.map((d) => Conteo.fromMap(d.data())).toList();
    lista.sort((a, b) => a.modelo.compareTo(b.modelo));
    return lista;
  });

  // Leer: conteos de un modelo
  Stream<List<Conteo>> leerPorModelo(String modelo) => _col
      .where('modelo', isEqualTo: modelo)
      .snapshots()
      .map((s) => s.docs.map((d) => Conteo.fromMap(d.data())).toList());

  // Actualizar
  Future<void> actualizarCantidad(String id, int cantidad) =>
      _col.doc(id).update({'cantidad': cantidad});

  // Eliminar
  Future<void> eliminar(String id) => _col.doc(id).delete();

  // Buscar en el catálogo por UPC (acepta texto o número)
  Future<Map<String, dynamic>?> buscarArticulo(String upc) async {
    final col = _db.collection('Productos');
    var r = await col.where('upc', isEqualTo: upc).limit(1).get();
    if (r.docs.isEmpty) {
      final n = int.tryParse(upc);
      if (n != null) {
        r = await col.where('upc', isEqualTo: n).limit(1).get();
      }
    }
    return r.docs.isEmpty ? null : r.docs.first.data();
  }

  // Diagnóstico temporal: quitar antes de generar el APK final
  Future<String> diagnostico() async {
    try {
      final r = await _db
          .collection('Productos')
          .get(const GetOptions(source: Source.server));
      final proyecto = _db.app.options.projectId;
      if (r.docs.isEmpty) {
        return 'Proyecto: $proyecto\nLa colección Productos está vacía o no existe aquí.';
      }
      final lineas = r.docs
          .map((d) =>
      '${d.id}: upc="${d.data()['upc']}" nombre=${d.data()['nombre']} talla=${d.data()['talla']}')
          .join('\n');
      return 'Proyecto: $proyecto\n$lineas';
    } catch (e) {
      return 'Error: $e';
    }
  }
}