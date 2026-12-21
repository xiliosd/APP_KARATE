import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/program/program.dart';
import '../../domain/program/program_validator.dart';

/// Source of the karate program the app teaches.
abstract class ProgramRepository {
  Future<Program> loadActiveProgram();
}

/// Reads the program bundled with the app and refuses an inconsistent one,
/// so a content mistake is caught at load time and not mid-practice.
class AssetProgramRepository implements ProgramRepository {
  AssetProgramRepository(
    this.bundle, {
    this.path = 'assets/programs/liga-bogota.json',
  });

  final AssetBundle bundle;
  final String path;

  @override
  Future<Program> loadActiveProgram() async {
    final text = await bundle.loadString(path);
    final program = Program.fromJson(jsonDecode(text) as Map<String, dynamic>);
    final errors = validateProgram(program);
    if (errors.isNotEmpty) {
      throw ProgramFormatException(
        'invalid program "$path": ${errors.length} problem(s)',
        errors: errors,
      );
    }
    return program;
  }
}
