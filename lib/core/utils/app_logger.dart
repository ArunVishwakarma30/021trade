import 'package:logger/logger.dart';

/// App-wide logger.
final Logger appLogger = Logger(printer: PrettyPrinter(methodCount: 0));
