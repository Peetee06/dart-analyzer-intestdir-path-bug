import 'foo.dart';

// This file lives in lib/ — it is PRODUCTION code, not a test.
// `invalid_use_of_visible_for_testing_member` MUST be reported here.
Foo makeFoo() => Foo.forTest();
