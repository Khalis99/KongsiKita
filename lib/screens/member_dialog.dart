import 'package:flutter/material.dart';

import '../models.dart';

/// Asks for a person's name, phone and DuitNow ID. Pass [existing] to edit.
Future<Member?> showMemberDialog(BuildContext context, {required String newId, Member? existing}) {
  final name = TextEditingController(text: existing?.name);
  final phone = TextEditingController(text: existing?.phone);
  final duitNow = TextEditingController(text: existing?.duitNowId);
  final formKey = GlobalKey<FormState>();

  return showDialog<Member>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(existing == null ? 'Add person' : 'Edit ${existing.name}'),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone (for WhatsApp reminders)', hintText: '012 345 6789'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: duitNow,
                decoration: const InputDecoration(
                  labelText: 'DuitNow ID (optional)',
                  hintText: 'Phone, IC or account number',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(
              ctx,
              Member(
                id: existing?.id ?? newId,
                name: name.text.trim(),
                phone: phone.text.trim(),
                duitNowId: duitNow.text.trim(),
              ),
            );
          },
          child: Text(existing == null ? 'Add' : 'Save'),
        ),
      ],
    ),
  );
}
