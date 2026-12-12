import 'package:cloud_firestore/cloud_firestore.dart';

class Conteo {
  final String id, modelo, talla, usuarioId;
  final int cantidad;

  Conteo(this.id, this.modelo, this.talla, this.cantidad, this.usuarioId);

  Map<String, dynamic> toMap() => {
        'id': id,
        'modelo': modelo,
        'talla': talla,
        'cantidad': cantidad,
        'usuarioId': usuarioId,
        'fecha': FieldValue.serverTimestamp(),
      };

  factory Conteo.fromMap(Map<String, dynamic> m) =>
      Conteo(m['id'], m['modelo'], m['talla'], m['cantidad'], m['usuarioId']);
}