const fs = require('fs');
const path = require('path');
const vm = require('vm');

const baseDir = path.resolve(__dirname, '..', 'entry', 'src', 'main', 'resources', 'rawfile');

function loadScript(context, relativePath) {
  const filePath = path.join(baseDir, relativePath);
  const source = fs.readFileSync(filePath, 'utf8');
  vm.runInContext(source, context, { filename: relativePath });
}

function createEditor(lines) {
  return {
    getLine(lineNumber) {
      return lines[lineNumber] || '';
    },
    lastLine() {
      return lines.length - 1;
    }
  };
}

function assertEqual(actual, expected, message) {
  if (actual !== expected) {
    throw new Error(message + ': expected ' + expected + ', got ' + actual);
  }
}

function zoneFor(context, lines, lineNumber) {
  const editor = createEditor(lines);
  return context.window.workspaceAutoPairContext.getAutoPairContext(
    editor,
    { line: lineNumber, ch: 0 },
    { hasActiveFile: () => true }
  ).zone;
}

function runCase(context, testCase) {
  testCase.expectations.forEach((expectation) => {
    const actual = zoneFor(context, testCase.lines, expectation.line);
    assertEqual(actual, expectation.zone, testCase.name + ' line ' + expectation.line);
  });
  console.log('[PASS]', testCase.name);
}

function run() {
  const context = {
    console,
    window: {}
  };
  vm.createContext(context);
  loadScript(context, 'workspace/workspace-autopair-context.js');

  [
    {
      name: 'closed fenced block body is fenced code',
      lines: ['~~~js', 'const a = 1;', '~~~', 'plain markdown'],
      expectations: [
        { line: 0, zone: 'fence_line' },
        { line: 1, zone: 'fenced_code' },
        { line: 2, zone: 'fence_line' },
        { line: 3, zone: 'markdown' }
      ]
    },
    {
      name: 'markdown between fenced blocks stays markdown',
      lines: ['~~~js', 'const a = 1;', '~~~', 'plain markdown', '~~~py', 'print(1)', '~~~'],
      expectations: [
        { line: 1, zone: 'fenced_code' },
        { line: 3, zone: 'markdown' },
        { line: 5, zone: 'fenced_code' }
      ]
    },
    {
      name: 'unclosed fenced block body is fenced code',
      lines: ['before', '```js', 'const a = 1;', 'still code'],
      expectations: [
        { line: 0, zone: 'markdown' },
        { line: 1, zone: 'fence_line' },
        { line: 2, zone: 'fenced_code' },
        { line: 3, zone: 'fenced_code' }
      ]
    },
    {
      name: 'different marker inside fenced block does not close it',
      lines: ['~~~js', '```not closing', 'still code', '~~~', 'markdown'],
      expectations: [
        { line: 1, zone: 'fence_line' },
        { line: 2, zone: 'fenced_code' },
        { line: 4, zone: 'markdown' }
      ]
    }
  ].forEach((testCase) => runCase(context, testCase));
}

try {
  run();
} catch (err) {
  console.error('[FAIL]', err && err.message ? err.message : err);
  process.exitCode = 1;
}
