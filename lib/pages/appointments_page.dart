import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'; // <-- IMPORT NECESARIO
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'appointment_edit_page.dart';
import 'appointment_form_page.dart';

class AppointmentsPage extends StatefulWidget {
  const AppointmentsPage({super.key});

  @override
  State<AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends State<AppointmentsPage> {
  String? _editingDocId;

  @override
  Widget build(BuildContext context) {
    return _editingDocId == null
        ? _buildListView()
        : AppointmentEditPage(
            docId: _editingDocId!,
            key: ValueKey(_editingDocId),
          );
  }

  Widget _buildListView() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('No autenticado')));
    }

    final query = FirebaseFirestore.instance
        .collection('appointments')
        .where('patientId', isEqualTo: user.uid)
        .orderBy('fechaHora');

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFF),
      appBar: AppBar(
        title: const Text('Mis Citas'),
        backgroundColor: const Color(0xFF5AA9E6),
        centerTitle: true,
        elevation: 3,
      ),

      floatingActionButton: CupertinoButton.filled(
        child: const Icon(Icons.add, size: 24),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AppointmentFormPage(),
            ),
          );
        },
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CupertinoActivityIndicator(radius: 18));
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty && _editingDocId != null) {
            setState(() => _editingDocId = null);
          }

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No tienes citas agendadas',
                style: TextStyle(
                  fontSize: 18,
                  color: Color(0xFF1B4965),
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView.builder(
              itemCount: docs.length,
              itemBuilder: (context, i) {
                final doc = docs[i];
                final data = doc.data() as Map<String, dynamic>;
                final fecha = (data['fechaHora'] as Timestamp).toDate();

                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5AA9E6).withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.calendar_today,
                        color: Color(0xFF5AA9E6),
                      ),
                    ),
                    title: Text(
                      data['motivo'] ?? 'Sin motivo',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B4965),
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        '${fecha.day.toString().padLeft(2, '0')}/'
                        '${fecha.month.toString().padLeft(2, '0')}/'
                        '${fecha.year} - '
                        '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),

                    // ✅ AQUÍ REEMPLAZAMOS PopupMenuButton → CupertinoActionSheet
                    trailing: GestureDetector(
                      child: const Icon(Icons.more_vert, color: Colors.black54),
                      onTap: () {
                        showCupertinoModalPopup(
                          context: context,
                          builder: (context) => CupertinoActionSheet(
                            title: const Text("Opciones de la Cita"),
                            message: const Text("Selecciona una acción"),
                            actions: [
                              CupertinoActionSheetAction(
                                child: const Text("Editar cita"),
                                onPressed: () {
                                  Navigator.pop(context);
                                  setState(() => _editingDocId = doc.id);
                                },
                              ),
                              CupertinoActionSheetAction(
                                isDestructiveAction: true,
                                child: const Text("Eliminar cita"),
                                onPressed: () {
                                  Navigator.pop(context);
                                  _confirmDelete(context, doc.id);
                                },
                              ),
                            ],
                            cancelButton: CupertinoActionSheetAction(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("Cancelar"),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, String docId) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text("Eliminar cita"),
        content: const Text("¿Seguro que deseas eliminar esta cita?"),
        actions: [
          CupertinoDialogAction(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text("Eliminar"),
            onPressed: () async {
              Navigator.pop(context); // Cierra el diálogo de confirmación

              await FirebaseFirestore.instance
                  .collection('appointments')
                  .doc(docId)
                  .delete();

              if (!mounted) return;

              // ✅ Evita que intente usar un doc inexistente
              setState(() => _editingDocId = null);

              // ✅ Mostrar alerta de eliminación exitosa
              showCupertinoDialog(
                context: context,
                builder: (context) => CupertinoAlertDialog(
                  title: const Text("Cita eliminada"),
                  content: const Text("La cita fue eliminada correctamente."),
                  actions: [
                    CupertinoDialogAction(
                      child: const Text("OK"),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
