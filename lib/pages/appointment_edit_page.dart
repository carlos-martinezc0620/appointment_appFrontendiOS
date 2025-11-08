import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart'; // ✅ AÑADIDO

class AppointmentEditPage extends StatefulWidget {
  final String docId;
  const AppointmentEditPage({required this.docId, super.key});

  @override
  State<AppointmentEditPage> createState() => _AppointmentEditPageState();
}

class _AppointmentEditPageState extends State<AppointmentEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _motivoController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _doctorId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAppointment(); // 📌 Cargar los datos existentes de la cita
  }

  /// 📌 Carga la cita desde Firebase y llena los campos
  Future<void> _loadAppointment() async {
    final doc = await FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.docId)
        .get();

    if (!doc.exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La cita ya no existe o fue eliminada')),
      );
      Navigator.pop(context);
      return;
    }

    final data = doc.data()!;
    setState(() {
      _motivoController.text = data['motivo'] ?? '';
      final fecha = (data['fechaHora'] as Timestamp).toDate();
      _selectedDate = fecha;
      _selectedTime = TimeOfDay(hour: fecha.hour, minute: fecha.minute);
      _doctorId = data['doctorId'];
      _loading = false;
    });
  }

  /// 📅 Seleccionar fecha
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  /// 🕒 Seleccionar hora
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  /// 💾 Guardar cambios en Firebase
  Future<void> _saveAppointment() async {
    if (!_formKey.currentState!.validate() ||
        _selectedDate == null ||
        _selectedTime == null ||
        _doctorId == null)
      return;

    final newDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.docId)
        .update({
          'motivo': _motivoController.text.trim(),
          'doctorId': _doctorId,
          'fechaHora': Timestamp.fromDate(newDateTime),
          'updatedAt': Timestamp.now(),
        });

    if (!mounted) return;

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text("Cita editada"),
        content: const Text("La cita se actualizó correctamente."),
        actions: [
          CupertinoDialogAction(
            child: const Text("OK"),
            onPressed: () => Navigator.pop(context), // cerrar alerta
          ),
          CupertinoDialogAction(
            child: const Text("Regresar"),
            onPressed: () {
              Navigator.pop(context); // cerrar alerta
              Navigator.pop(context); // regresar a lista
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6FBFF),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFF),
      appBar: AppBar(
        title: const Text('Editar Cita'),
        backgroundColor: const Color(0xFF5AA9E6),
        centerTitle: true,
        elevation: 3,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          elevation: 5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: _motivoController,
                    decoration: InputDecoration(
                      labelText: 'Motivo de la cita',
                      prefixIcon: const Icon(Icons.edit_calendar_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Campo obligatorio' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: _doctorId,
                    onChanged: (v) => _doctorId = v,
                    decoration: InputDecoration(
                      labelText: 'ID del Doctor',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: Text(
                      _selectedDate == null
                          ? 'Seleccionar fecha'
                          : 'Fecha: ${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                    ),
                    leading: const Icon(Icons.calendar_today),
                    tileColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    title: Text(
                      _selectedTime == null
                          ? 'Seleccionar hora'
                          : 'Hora: ${_selectedTime!.format(context)}',
                    ),
                    leading: const Icon(Icons.access_time),
                    tileColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 25),
                  ElevatedButton.icon(
                    onPressed: _saveAppointment,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Guardar Cambios'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5AA9E6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
