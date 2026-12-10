import assert from 'node:assert/strict';
import { test } from 'node:test';
import { changedLines, rangesOf } from './changed.ts';

const diff = `diff --git a/apps/server/src/a.ts b/apps/server/src/a.ts
index 1..2 100644
--- a/apps/server/src/a.ts
+++ b/apps/server/src/a.ts
@@ -3 +3 @@ export function one() {
-  return 1;
+  return 2;
@@ -10,0 +11,2 @@ function two() {
+  const x = 1;
+  return x;
@@ -12,2 +14,0 @@ function three() {
-  gone();
-  gone();
@@ -20 +20,4 @@
-  four();
+  four(1);
+  four(2);
+  four(3);
+  four(4);
diff --git a/apps/server/src/b.ts b/apps/server/src/b.ts
deleted file mode 100644
--- a/apps/server/src/b.ts
+++ /dev/null
@@ -1,2 +0,0 @@
-export const b = 1;
-export const c = 2;
diff --git a/packages/core/src/c.ts b/packages/core/src/c.ts
new file mode 100644
--- /dev/null
+++ b/packages/core/src/c.ts
@@ -0,0 +1,3 @@
+export const c = 1;
+export const d = 2;
+export const e = 3;
`;

test('the lines a diff adds or changes, in each file it leaves, joined where they touch', () => {
  assert.deepEqual(
    changedLines(diff),
    new Map([
      ['apps/server/src/a.ts', [[3, 3], [11, 12], [20, 23]]],
      ['packages/core/src/c.ts', [[1, 3]]],
    ]),
  );
});

test('ranges side by side are one; a range is named as Stryker names it', () => {
  const touching = '+++ b/x.ts\n@@ -1,2 +1,2 @@\n@@ -3 +3 @@\n@@ -9 +9,2 @@\n';
  assert.deepEqual(rangesOf(changedLines(touching)), ['x.ts:1-3', 'x.ts:9-10']);
});

test('nothing changed is nothing to run', () => {
  assert.deepEqual(rangesOf(changedLines('')), []);
});
