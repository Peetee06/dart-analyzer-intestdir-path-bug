# Dart analyzer `inTestDir` absolute-path bug

Minimal reproduction for a bug in the Dart analyzer: whether a file is treated
as **test code** is decided by a naive substring match (`path.contains('/test/')`)
against the file's **absolute path**, instead of its path relative to the
package root.

When a package is checked out under any ancestor directory named `test` — for
example a `git worktree` at `.../worktrees/test/my-branch/` — *every* file in
the package, **including `lib/` production code**, is misclassified as test
code.

## Visible effect

`invalid_use_of_visible_for_testing_member` silently stops firing anywhere in
the package: a `@visibleForTesting` member can be called from production code
with no diagnostic. It also causes false-positive `unnecessary_ignore`
diagnostics on `// ignore:` comments that are genuinely required.

## Reproduce

```sh
./verify.sh
```

The script copies this byte-identical package to two locations and runs
`dart analyze` in each:

| Checkout path                | Expected         | Actual           |
| ---------------------------- | ---------------- | ---------------- |
| `.../clean/pkg`              | 1 warning        | 1 warning ✅     |
| `.../test/pkg` (parent dir named `test`) | 1 warning | **0 warnings** ❌ |

The package contents are identical; only the checkout location differs.

`lib/production_caller.dart` calls `Foo.forTest()` — a `@visibleForTesting`
member declared in `lib/foo.dart`. Because the caller is in `lib/`, it is
production code and the use **must** be flagged.

## Root cause

`pkg/analyzer/lib/src/utilities/extensions/ast.dart`, the
`CompilationUnit.inTestDir` getter (verified present on `main`):

```dart
bool get inTestDir {
  var declaredFragment = this.declaredFragment;
  if (declaredFragment == null) return false;
  var pathContext =
      declaredFragment.element.session.resourceProvider.pathContext;
  var path = declaredFragment.source.fullName;        // absolute path
  return switch (pathContext.separator) {
    '/' => const ['/test/', '/integration_test/', '/test_driver/', '/testing/']
        .any(path.contains),                          // substring of absolute path
    r'\' => const [r'\test\', r'\integration_test\', r'\test_driver\', r'\testing\']
        .any(path.contains),
    _ => false,
  };
}
```

`source.fullName` is absolute, and `path.contains('/test/')` matches a `test`
segment anywhere in it — including ancestors of the package root.

## Suggested fix

Whether a file is test code is a property of its location *inside its package*,
not of the absolute checkout path. The analyzer already exposes the correct
primitives — `WorkspacePackage.root` and `WorkspacePackage.isInTestDirectory(File)`
in `pkg/analyzer/lib/workspace/workspace.dart`. `inTestDir` should resolve the
file path relative to the enclosing package root before matching, or delegate
to `WorkspacePackage.isInTestDirectory`.

## Relation to existing issues

Distinct from [#62070](https://github.com/dart-lang/sdk/issues/62070) and
[#62634](https://github.com/dart-lang/sdk/issues/62634), which describe the
*inverse* symptom (a real test directory with a non-`test` name being missed).
Here the `/test/` segment comes from a directory **above the package root** and
is unrelated to the package's own layout.

## Environment

- Dart SDK 3.11.1 (stable), macOS arm64 — bug also confirmed in the
  `inTestDir` source on `dart-lang/sdk@main`.
