import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'; // ✅ NECESARIO
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppointmentFormPage extends StatefulWidget {
  const AppointmentFormPage({super.key});

  @override
  State<AppointmentFormPage> createState() => _AppointmentFormPageState();
}

class _AppointmentFormPageState extends State<AppointmentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _motivoController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _doctorId;

  Future<void> _saveAppointment() async {
    if (!_formKey.currentState!.validate() ||
        _selectedDate == null ||
        _selectedTime == null ||
        _doctorId == null)
      return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final newDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    await FirebaseFirestore.instance.collection('appointments').add({
      'motivo': _motivoController.text.trim(),
      'doctorId': _doctorId,
      'patientId': user.uid,
      'fechaHora': Timestamp.fromDate(newDateTime),
      'createdAt': Timestamp.now(),
    });

    if (!mounted) return;

    // ✅ ALERTA TIPO iOS
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text("Cita guardada"),
        content: const Text("La cita ha sido agendada exitosamente."),
        actions: [
          CupertinoDialogAction(
            child: const Text("OK"),
            onPressed: () {
              Navigator.pop(context); // Cierra el dialogo
              Navigator.pop(context); // Regresa a la pantalla anterior
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: Colors.white,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: CupertinoButton(
                child: const Text("Listo"),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                minimumDate: DateTime.now(),
                initialDateTime: _selectedDate ?? DateTime.now(),
                onDateTimeChanged: (date) {
                  setState(() => _selectedDate = date);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  String getFormattedDate() {
    if (_selectedDate == null) return 'Seleccionar fecha';
    return 'Fecha: ${_selectedDate!.day.toString().padLeft(2, '0')}/'
        '${_selectedDate!.month.toString().padLeft(2, '0')}/'
        '${_selectedDate!.year}';
  }

  String getFormattedTime() {
    if (_selectedTime == null) return 'Seleccionar hora';
    final hour = _selectedTime!.hour.toString().padLeft(2, '0');
    final minute = _selectedTime!.minute.toString().padLeft(2, '0');
    return 'Hora: $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFF),
      appBar: AppBar(
        title: const Text('Agendar Cita'),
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
                  const Text(
                    "Detalles de la cita",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B4965),
                    ),
                  ),
                  const SizedBox(height: 20),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: Colors.white,
                    title: Text(getFormattedDate()),
                    leading: const Icon(
                      Icons.calendar_today,
                      color: Color(0xFF5AA9E6),
                    ),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: Colors.white,
                    title: Text(getFormattedTime()),
                    leading: const Icon(
                      Icons.access_time,
                      color: Color(0xFF5AA9E6),
                    ),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 25),
                  CupertinoButton.filled(
                    onPressed: _saveAppointment,
                    child: const Text('Guardar Cita'),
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
