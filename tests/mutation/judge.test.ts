import assert from 'node:assert/strict';
import { test } from 'node:test';
import { judge, said } from './judge.ts';
import type { Mutant, Report } from './judge.ts';

const at = (line: number, column: number, end: number): Mutant['location'] => ({ start: { line, column }, end: { line, column: end } });
const report: Report = {
  files: {
    'lib/a.dart': {
      source: 'int turn = 0;\nif (n > 20) fail();\nok();\n',
      mutants: [
        { mutatorName: 'NumberLiteral', replacement: '1', status: 'Survived', location: at(1, 12, 13) },
        { mutatorName: 'EqualityOperator', replacement: '>=', status: 'Survived', location: at(2, 7, 8) },
        { mutatorName: 'RemoveCall', replacement: ';', status: 'Killed', location: at(3, 1, 6) },
        { mutatorName: 'ConditionalExpression', replacement: 'true', status: 'NoCoverage', location: at(2, 5, 11) },
      ],
    },
    'lib/b.dart': { source: 'b();\n', mutants: [{ mutatorName: 'RemoveCall', replacement: ';', status: 'Survived', location: at(1, 1, 5) }] },
  },
};

test('only the mutants of the lines asked about; one that survived or ran no test is one no test told', () => {
  const { asked, survivors, equivalent } = judge(['app/lib/a.dart:2-3'], report, 'app/', []);
  assert.deepEqual(asked.map((m) => m.at), ['app/lib/a.dart:2:7', 'app/lib/a.dart:3:1', 'app/lib/a.dart:2:5']);
  assert.deepEqual(survivors.map((m) => [m.at, m.status]), [['app/lib/a.dart:2:7', 'Survived'], ['app/lib/a.dart:2:5', 'NoCoverage']]);
  assert.deepEqual(equivalent, []);
  assert.equal(said(survivors[0]!), '  app/lib/a.dart:2:7 EqualityOperator (Survived; at 7 of the line)\n    - if (n > 20) fail();\n    + if (n >= 20) fail();');
});

test('a whole file is every line of it; another file is not asked about', () => {
  assert.equal(judge(['app/lib/a.dart'], report, 'app/', []).asked.length, 4);
});

test('a mutant known to be the same program is set apart, found by its line as written wherever that line has moved', () => {
  const known = { file: 'app/lib/a.dart', line: 'int turn = 0;', at: 12, mutator: 'NumberLiteral', replacement: '1', why: 'only compared' };
  const { survivors, equivalent } = judge(['app/lib/a.dart'], report, 'app/', [known]);
  assert.deepEqual(equivalent.map((m) => m.at), ['app/lib/a.dart:1:12']);
  assert.equal(survivors.length, 2);
  assert.equal(judge(['app/lib/a.dart'], report, 'app/', [{ ...known, replacement: '2' }]).equivalent.length, 0, 'another change of the same line is not');
});

test('the same change in another place of the same line is another mutant', () => {
  const twice: Report = {
    files: {
      'lib/a.dart': {
        source: '  return n < 1 || n < 2;\n',
        mutants: [10, 19].map((column) => ({ mutatorName: 'EqualityOperator', replacement: '<=', status: 'Survived', location: at(1, column + 2, column + 3) })),
      },
    },
  };
  const known = { file: 'lib/a.dart', line: 'return n < 1 || n < 2;', at: 19, mutator: 'EqualityOperator', replacement: '<=', why: 'the second only' };
  const { survivors, equivalent } = judge(['lib/a.dart'], twice, '', [known]);
  assert.deepEqual(survivors.map((m) => m.place), [10]);
  assert.deepEqual(equivalent.map((m) => m.place), [19]);
});
