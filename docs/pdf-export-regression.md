# PDF Export Regression Sample

This document is a manual regression fixture for MDKit PDF export. It is intentionally long enough to span multiple pages and includes common Markdown structures that have caused export issues before.

## Basic Markdown

MDKit should export this document with a white page background, dark text, readable margins, and automatic pagination. The output should not inherit the editor theme.

Checklist:

- The PDF has more than one page.
- Page scale looks like A4 paper, not a tiny page inside a huge canvas.
- The file tree and editor are restored after leaving print preview.
- Code blocks, tables, links, and formulas remain readable.

Visit [OpenHarmony](https://www.openharmony.cn/) as a normal Markdown link.

> This blockquote should stay visually distinct and should not inherit a dark preview theme during PDF export.

## Lists

1. First ordered item with inline code `const value = 42`.
2. Second ordered item with inline math $a^2 + b^2 = c^2$.
3. Third ordered item with emphasis and strong text.

- Unordered item A
- Unordered item B
- Unordered item C

## Table

| Feature | Expected PDF behavior | Notes |
| --- | --- | --- |
| Headings | Clear hierarchy | H1 and H2 should be readable |
| Code | Monospace and wrapped | Long lines should not disappear |
| Tables | Visible borders | Cell padding should be stable |
| Math | Rendered by KaTeX | Inline and block math should survive export |
| Long docs | Multiple pages | The page range should show more than 1 |

## Code Blocks

JavaScript:

```js
function fibonacci(n) {
  if (n <= 1) {
    return n;
  }
  return fibonacci(n - 1) + fibonacci(n - 2);
}

for (let i = 0; i < 10; i++) {
  console.log(i, fibonacci(i));
}
```

ArkTS-like sample:

```ts
class ExportState {
  fileName: string = 'notes.pdf';
  pageCount: number = 0;

  markPrinted(pageCount: number): void {
    this.pageCount = Math.max(0, pageCount);
  }
}
```

A long line should wrap or remain readable:

```text
This-is-a-very-long-line-used-to-check-PDF-code-block-wrapping-and-horizontal-overflow-handling-without-losing-content-or-breaking-the-page-layout-in-the-exported-file.
```

## Math

Inline math should render within a paragraph: $E = mc^2$, $\alpha + \beta = \gamma$, and $\int_0^1 x^2 dx = \frac{1}{3}$.

Block math:

$$
\nabla \cdot \vec{E} = \frac{\rho}{\varepsilon_0}
$$

$$
\sum_{i=1}^{n} i = \frac{n(n + 1)}{2}
$$

Malformed math should show the existing fallback instead of breaking the whole export:

$$
\frac{1}{
$$

## Page Break Stress

The following sections repeat normal content to force pagination. Check that export does not become a single truncated page.

### Section 1

Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer non risus sed justo porta luctus. Donec dignissim, magna id porta congue, lectus massa dictum orci, vitae ultrices justo erat sed erat.

```js
const section = 1;
console.log('PDF regression section', section);
```

### Section 2

Praesent commodo, mi vel gravida tristique, sem massa porta risus, ut facilisis tortor risus non lectus. Integer in ipsum nec sapien blandit pretium.

$$
x_2 = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
$$

### Section 3

Aliquam erat volutpat. Vestibulum ante ipsum primis in faucibus orci luctus et ultrices posuere cubilia curae; Sed non ultrices libero.

| Column A | Column B | Column C |
| --- | --- | --- |
| Row 1 | Text | 100 |
| Row 2 | More text | 200 |
| Row 3 | Final text | 300 |

### Section 4

Curabitur pulvinar neque a orci tempor, non elementum nunc gravida. Nunc convallis orci sit amet ligula pulvinar, non luctus nibh scelerisque.

### Section 5

Suspendisse potenti. Sed nec dolor volutpat, porta magna et, cursus lectus. Vivamus in ipsum ac neque iaculis rhoncus.

### Section 6

Donec euismod leo et elit convallis, non gravida orci rhoncus. Aenean a sem eget est molestie consequat.

### Section 7

Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Morbi sed libero justo.

### Section 8

Nam pretium, nibh at feugiat condimentum, justo risus finibus nibh, non sagittis metus risus a neque.

### Section 9

Maecenas aliquam porta lorem, sit amet sollicitudin enim commodo vitae. Integer accumsan magna id lectus faucibus lacinia.

### Section 10

Final section. The last line should appear normally, and the generated PDF should include all previous sections without truncation.
