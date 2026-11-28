/// Crea la base de datos inicial (datos/axios.db) y la llena con el manual
/// y las señales de la semana 1.
///
/// Se corre desde la carpeta cli/:
///
///   dart run bin/crear_bd.dart            crea la base
///   dart run bin/crear_bd.dart --rehacer  la borra y la crea otra vez
///
/// La base no se sube al repositorio (*.db está en .gitignore), por eso
/// hay que crearla con este programa la primera vez.
///
/// Los archivos se cargan en este orden:
///   1. lexico_inicial.csv   palabras del manual v0.7
///   2. senales_semana1.txt  las 15 señales de la semana 1
///
/// El léxico va primero porque el traductor y las correcciones del manual
/// leen las palabras de la base. La semana 2 no se carga aquí, esa se
/// agrega después con `cargar datos/senales_semana2.txt`.
library;

import 'dart:io';

import 'package:cli/cli.dart';

// Orden de carga, no cambiarlo.
const _archivos = ['lexico_inicial.csv', 'senales_semana1.txt'];

void main(List<String> args) {
  final rehacer = args.contains('--rehacer');

  // Busca la carpeta datos/ tanto desde cli/ como desde la raíz del repo.
  String? datos;
  for (final ruta in ['datos', 'cli/datos']) {
    if (Directory('$ruta/espanol').existsSync()) {
      datos = ruta;
      break;
    }
  }
  if (datos == null) {
    stderr.writeln('No se encontró la carpeta datos/. '
        'Ejecútalo desde la carpeta cli/.');
    exit(1);
  }

  // Si ya hay una base no se toca, a menos que se pida --rehacer.
  final rutaBd = '$datos/axios.db';
  final archivoBd = File(rutaBd);
  if (archivoBd.existsSync()) {
    if (!rehacer) {
      stderr.writeln('Ya existe $rutaBd. '
          'Usa --rehacer para borrarla y empezar de nuevo '
          '(se pierde el historial).');
      exit(1);
    }
    archivoBd.deleteSync();
  }

  // AxiosCli crea las tablas al abrir la base si no existen.
  final axios = AxiosCli.crear(rutaDatos: datos, rutaBd: rutaBd);
  try {
    for (final nombre in _archivos) {
      final r = axios.cargar('$datos/$nombre');
      stdout.writeln('[OK] ${r.filas} filas de ${r.tipo} desde "${r.archivo}".');
    }

    // Una palabra cualquiera del manual para ver que el léxico sí quedó.
    final agua = axios.palabra('agua');
    if (agua == null) {
      throw StateError('"agua" no quedó en el léxico');
    }
    stdout.writeln('[OK] agua = ${agua.kethari} (Kethari), ${agua.ozh} (Ozh).');
    stdout.writeln('Base de datos lista en "$rutaBd".');
  } catch (e) {
    stderr.writeln('Error al crear la base de datos: $e');
    stderr.writeln('Corrige el error y vuelve a correrlo con --rehacer.');
    exitCode = 1;
  } finally {
    axios.cerrar();
  }
}