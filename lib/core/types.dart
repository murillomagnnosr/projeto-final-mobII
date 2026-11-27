import 'package:uuid/uuid.dart';

/// Gera identificadores únicos (injetável para testes determinísticos).
typedef IdGenerator = String Function();

/// Fornece a data/hora atual (injetável para testes).
typedef Clock = DateTime Function();

String uuidGenerator() => const Uuid().v4();

DateTime systemClock() => DateTime.now();

/// Remove a parte de horário de uma data.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
