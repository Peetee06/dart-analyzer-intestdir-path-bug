import 'package:meta/meta.dart';

class Foo {
  Foo._();

  /// Only meant for this package's tests.
  @visibleForTesting
  static Foo forTest() => Foo._();
}
