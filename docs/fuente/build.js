const fs = require('fs');
const path = require('path');
const D = require('docx');
const C = require(path.join(__dirname, 'contenido.js'));
const OUT = process.argv[2];
const IMG = process.argv[3];

const FONT = 'Arial', MONO = 'Consolas';
const AZUL = '1E6FD9', ROSA = 'E2508C', OSCURO = '23203A';
const W = 12240 - 2 * 1300; // ancho útil

function runs(text, base = {}) {
  const out = [];
  text.split(/(\*\*[^*]+\*\*)/).forEach(s => {
    if (!s) return;
    if (s.startsWith('**')) out.push(new D.TextRun({ text: s.slice(2, -2), bold: true, font: FONT, ...base }));
    else out.push(new D.TextRun({ text: s, font: FONT, ...base }));
  });
  return out;
}
const border = { style: D.BorderStyle.SINGLE, size: 4, color: 'B9C3D6' };
const borders = { top: border, bottom: border, left: border, right: border };

function table(head, rows) {
  const n = head.length;
  const lens = head.map((h, i) => Math.max(h.length, ...rows.map(r => Math.min(r[i].length, 70))));
  const tot = lens.reduce((a, b) => a + Math.max(b, 6), 0);
  let widths = lens.map(l => Math.floor(W * Math.max(l, 6) / tot));
  widths[n - 1] += W - widths.reduce((a, b) => a + b, 0);
  const cell = (t, i, hdr, alt) => new D.TableCell({
    width: { size: widths[i], type: D.WidthType.DXA }, borders,
    shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: hdr ? AZUL : (alt ? 'EEF4FD' : 'FFFFFF') },
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: [new D.Paragraph({ children: runs(t, { size: 19, color: hdr ? 'FFFFFF' : '222222', bold: hdr || undefined }) })],
  });
  return new D.Table({
    width: { size: W, type: D.WidthType.DXA }, columnWidths: widths,
    rows: [new D.TableRow({ tableHeader: true, children: head.map((h, i) => cell(h, i, true)) }),
      ...rows.map((r, k) => new D.TableRow({ cantSplit: true, children: r.map((t, i) => cell(t, i, false, k % 2 === 1)) }))],
  });
}

const kids = [];
// Portada
kids.push(new D.Paragraph({ spacing: { before: 1400 }, alignment: D.AlignmentType.CENTER,
  children: [new D.TextRun({ text: 'BUBBLE', font: FONT, size: 72, bold: true, color: AZUL })] }));
kids.push(new D.Paragraph({ alignment: D.AlignmentType.CENTER,
  children: [new D.TextRun({ text: 'PANIC', font: FONT, size: 72, bold: true, color: ROSA })] }));
kids.push(new D.Paragraph({ alignment: D.AlignmentType.CENTER, spacing: { before: 200, after: 300 },
  children: [new D.TextRun({ text: 'Guía maestra del juego de Roblox — etapas, requisitos, skills y guías', font: FONT, size: 28, color: OSCURO })] }));
kids.push(new D.Paragraph({ alignment: D.AlignmentType.CENTER, children: [new D.ImageRun({
  type: 'png', data: fs.readFileSync(IMG), transformation: { width: 330, height: 315 } })] }));
kids.push(new D.Paragraph({ alignment: D.AlignmentType.CENTER, spacing: { before: 300 },
  children: [new D.TextRun({ text: 'Estilo STUD · bloques biselados · animales con personalidad', font: FONT, size: 22, italics: true, color: '666666' })] }));
kids.push(new D.Paragraph({ alignment: D.AlignmentType.CENTER,
  children: [new D.TextRun({ text: 'Versión 3 (dos pulmones + Recámara de Globo) — diciembre 2026 · nombre de trabajo (se puede cambiar)', font: FONT, size: 20, color: '666666' })] }));
kids.push(new D.Paragraph({ children: [new D.PageBreak()] }));

for (const it of C) {
  const [k, a, b] = it;
  if (k === 'h1') kids.push(new D.Paragraph({ heading: D.HeadingLevel.HEADING_1, children: [new D.TextRun({ text: a })] }));
  else if (k === 'h2') kids.push(new D.Paragraph({ heading: D.HeadingLevel.HEADING_2, children: [new D.TextRun({ text: a })] }));
  else if (k === 'h3') kids.push(new D.Paragraph({ heading: D.HeadingLevel.HEADING_3, children: [new D.TextRun({ text: a })] }));
  else if (k === 'p') kids.push(new D.Paragraph({ spacing: { after: 120 }, children: runs(a) }));
  else if (k === 'b') a.forEach(t => kids.push(new D.Paragraph({ numbering: { reference: 'vi', level: 0 }, spacing: { after: 60 }, children: runs(t) })));
  else if (k === 'c') a.forEach(t => kids.push(new D.Paragraph({ spacing: { after: 70 }, indent: { left: 420, hanging: 360 },
    children: [new D.TextRun({ text: '☐\t', font: 'Segoe UI Symbol', size: 24, color: AZUL }), ...runs(t)],
    tabStops: [{ type: D.TabStopType.LEFT, position: 420 }] })));
  else if (k === 't') { kids.push(table(a, b)); kids.push(new D.Paragraph({ spacing: { after: 80 }, children: [] })); }
  else if (k === 'code') {
    a.forEach((l, i) => kids.push(new D.Paragraph({
      shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: 'F1F0F7' },
      border: { left: { style: D.BorderStyle.SINGLE, size: 18, color: ROSA, space: 6 } },
      spacing: { before: i === 0 ? 80 : 0, after: i === a.length - 1 ? 160 : 0 }, keepLines: true,
      children: [new D.TextRun({ text: l || ' ', font: MONO, size: 17, color: '2B2B40' })] })));
  }
  else if (k === 'note') kids.push(new D.Paragraph({
    shading: { type: D.ShadingType.CLEAR, color: 'auto', fill: 'FFF4D6' },
    border: { left: { style: D.BorderStyle.SINGLE, size: 24, color: 'F2A93B', space: 8 } },
    spacing: { before: 80, after: 160 }, children: runs(a, { italics: true }) }));
  else if (k === 'pb') kids.push(new D.Paragraph({ children: [new D.PageBreak()] }));
}

const doc = new D.Document({
  creator: 'Guía de desarrollo', title: 'Bubble Panic — Guía maestra',
  styles: {
    default: { document: { run: { font: FONT, size: 21 } } },
    paragraphStyles: [
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 34, bold: true, color: AZUL },
        paragraph: { spacing: { before: 240, after: 160 }, keepNext: true, outlineLevel: 0,
          border: { bottom: { style: D.BorderStyle.SINGLE, size: 12, color: ROSA, space: 4 } } } },
      { id: 'Heading2', name: 'Heading 2', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 27, bold: true, color: OSCURO }, paragraph: { spacing: { before: 260, after: 100 }, keepNext: true, outlineLevel: 1 } },
      { id: 'Heading3', name: 'Heading 3', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 23, bold: true, color: ROSA }, paragraph: { spacing: { before: 180, after: 60 }, keepNext: true, outlineLevel: 2 } },
    ],
  },
  numbering: { config: [{ reference: 'vi', levels: [{ level: 0, format: D.LevelFormat.BULLET, text: '•', alignment: D.AlignmentType.LEFT,
    style: { paragraph: { indent: { left: 420, hanging: 280 } } } }] }] },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1200, bottom: 1200, left: 1300, right: 1300 } }, titlePage: true },
    headers: { default: new D.Header({ children: [new D.Paragraph({ alignment: D.AlignmentType.RIGHT,
      children: [new D.TextRun({ text: 'Bubble Panic — Guía maestra', font: FONT, size: 16, color: '888888' })] })] }) },
    footers: { default: new D.Footer({ children: [new D.Paragraph({ alignment: D.AlignmentType.CENTER,
      children: [new D.TextRun({ children: ['Página ', D.PageNumber.CURRENT], font: FONT, size: 16, color: '888888' })] })] }) },
    children: kids,
  }],
});
D.Packer.toBuffer(doc).then(b => { fs.writeFileSync(OUT, b); console.log('ok', OUT); });
