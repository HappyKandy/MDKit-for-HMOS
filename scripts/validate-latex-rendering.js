const fs = require('fs');
const path = require('path');
const vm = require('vm');

const baseDir = path.resolve(__dirname, '..', 'entry', 'src', 'main', 'resources', 'rawfile');

function loadScript(context, relativePath) {
  const filePath = path.join(baseDir, relativePath);
  const source = fs.readFileSync(filePath, 'utf8');
  vm.runInContext(source, context, { filename: relativePath });
}

function createContext() {
  const context = {
    console,
    setTimeout,
    clearTimeout
  };

  context.global = context;
  context.window = context;
  context.document = {
    compatMode: 'CSS1Compat',
    createElement() {
      return { style: {}, firstChild: null, innerHTML: '' };
    },
    createElementNS() {
      return { style: {}, firstChild: null, innerHTML: '' };
    },
    createTextNode(text) {
      return { textContent: text };
    }
  };

  vm.createContext(context);
  return context;
}

function containsKatex(html) {
  return /class="katex(?:\s|")/.test(html);
}

function assert(condition, message) {
  if (!condition) {
    throw new Error(message);
  }
}

function run() {
  const context = createContext();
  [
    'vendor/markdown/markdown-it.min.js',
    'vendor/katex/katex.min.js',
    'workspace/workspace-math.js',
    'workspace/workspace-markdown.js'
  ].forEach((file) => loadScript(context, file));

  const md = context.createWorkspaceMarkdown();
  const cases = [
    {
      name: 'inline math renders',
      markdown: 'Inline $a+b$ test',
      expect: (html) => assert(containsKatex(html), 'Expected KaTeX inline output')
    },
    {
      name: 'display math renders',
      markdown: '$$\\int_0^1 x^2 dx$$',
      expect: (html) => assert(html.includes('class="math-block"') && html.includes('katex-display'),
        'Expected display math block output')
    },
    {
      name: 'currency-like text is not treated as math',
      markdown: 'Price is $5 and not math',
      expect: (html) => assert(!containsKatex(html), 'Currency-like text should not render as math')
    },
    {
      name: 'escaped dollar sign is preserved',
      markdown: 'Escaped \\$notmath$ text',
      expect: (html) => assert(!containsKatex(html), 'Escaped dollar syntax should not render as math')
    },
    {
      name: 'invalid formula shows fallback',
      markdown: '$\\\\notARealCommand{$',
      expect: (html) => assert(html.includes('math-error'), 'Invalid formula should show fallback')
    },
    {
      name: 'mixed markdown stays intact',
      markdown: 'Mix $E=mc^2$ and text\n\n```js\nconsole.log(1)\n```',
      expect: (html) => assert(containsKatex(html) && html.includes('class="hljs"'),
        'Math and code highlighting should coexist')
    }
  ];

  cases.forEach((testCase) => {
    const html = md.render(testCase.markdown);
    try {
      testCase.expect(html);
      console.log('[PASS]', testCase.name);
    } catch (err) {
      console.error('[DEBUG] markdown:', JSON.stringify(testCase.markdown));
      console.error('[DEBUG] html:', html);
      throw err;
    }
  });
}

try {
  run();
} catch (err) {
  console.error('[FAIL]', err && err.message ? err.message : err);
  process.exitCode = 1;
}
