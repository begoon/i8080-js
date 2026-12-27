// Draws benchmark.svg from the benchmark table in README.md.
//
//   node benchmark_chart.js

const fs = require('fs');
const path = require('path');

// Too slow for the scale of the others.
const SKIP = ['qjs'];

const readme = fs.readFileSync(path.join(__dirname, 'README.md'), 'utf8');
const lines = readme.split('\n');
const headerIndex = lines.findIndex((line) => line.startsWith('Implementation'));
if (headerIndex < 0) throw new Error('No benchmark table in README.md');

const cells = (line) => line.split('|').map((cell) => cell.trim());
const plain = (cell) => cell.replace(/[[\]]/g, '');

const machines = cells(lines[headerIndex]).slice(4);
const rows = [];
for (let i = headerIndex + 2; lines[i].includes('|'); i++) {
  const [implementation, language, engine, , ...times] = cells(lines[i]);
  const name = engine === '-' ? `${plain(implementation)} (${language})` : plain(engine);
  if (SKIP.includes(name)) continue;
  const seconds = times.map((time) => {
    const [min, sec] = time.split(':').map(Number);
    if (!Number.isFinite(min * 60 + sec)) throw new Error(`Bad time: ${time}`);
    return min * 60 + sec;
  });
  rows.push({ name, times, seconds });
}

const WIDTH = 800, LEFT = 160, RIGHT = 56, TOP = 104;
const BAR = 14, GAP = 2, GROUP_GAP = 16;
const groupHeight = machines.length * (BAR + GAP) - GAP;
const plotHeight = rows.length * (groupHeight + GROUP_GAP) - GROUP_GAP;
const height = TOP + plotHeight + 24;
const max = Math.max(...rows.flatMap((row) => row.seconds));
const scale = (WIDTH - LEFT - RIGHT) / max;

const out = [];
out.push(`<svg xmlns="http://www.w3.org/2000/svg" width="${WIDTH}" height="${height}" viewBox="0 0 ${WIDTH} ${height}" role="img" aria-labelledby="title">
<title id="title">Time to run all 4 tests by JavaScript engine and processor</title>
<style>
  .surface { fill: #ffffff; } .primary { fill: #191919; } .secondary { fill: #666666; }
  .axis { stroke: #d0d0d0; }
  .s0 { fill: #257de0; } .s1 { fill: #f47230; } .s2 { fill: #00b894; }
  text { font: 13px system-ui, -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; }
  .heading { font-size: 17px; font-weight: 600; }
  .value { font-size: 12px; font-variant-numeric: tabular-nums; }
  @media (prefers-color-scheme: dark) {
    .surface { fill: #191919; } .primary { fill: #efefef; } .secondary { fill: #9c9c9c; }
    .axis { stroke: #444444; }
    .s0 { fill: #338ced; } .s1 { fill: #e76624; } .s2 { fill: #00a888; }
  }
</style>
<rect class="surface" width="${WIDTH}" height="${height}" rx="6"/>
<text class="heading primary" x="24" y="32">Time to run all 4 tests</text>
<text class="secondary" x="24" y="53">min:sec, shorter is better; ${SKIP.join(', ')} is not shown because it takes far longer</text>`);

machines.forEach((machine, i) => {
  const x = 24 + i * 180;
  out.push(`<rect class="s${i}" x="${x}" y="70" width="12" height="12" rx="2"/>`);
  out.push(`<text class="primary" x="${x + 18}" y="81">${machine}</text>`);
});

rows.forEach((row, i) => {
  const top = TOP + i * (groupHeight + GROUP_GAP);
  out.push(`<text class="primary" x="${LEFT - 12}" y="${top + groupHeight / 2 + 4.5}" text-anchor="end">${row.name}</text>`);
  row.seconds.forEach((seconds, j) => {
    const y = top + j * (BAR + GAP);
    const w = +(seconds * scale).toFixed(1);
    out.push(`<path class="s${j}" d="M${LEFT} ${y}h${+(w - 4).toFixed(1)}a4 4 0 0 1 4 4v${BAR - 8}a4 4 0 0 1 -4 4H${LEFT}z"/>`);
    out.push(`<text class="value secondary" x="${+(LEFT + w + 6).toFixed(1)}" y="${y + 11}">${row.times[j]}</text>`);
  });
});

out.push(`<path class="axis" d="M${LEFT - 0.5} ${TOP - 4}V${TOP + plotHeight + 4}"/>`);
out.push('</svg>');
fs.writeFileSync(path.join(__dirname, 'benchmark.svg'), out.join('\n') + '\n');
