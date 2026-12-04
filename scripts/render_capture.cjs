// Render the actual saved acquisition by sample index, not calibrated time.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const repo = path.dirname(__dirname);
const file = path.join(repo, 'captures/no-trigger/IICE.vcd');
const text = fs.readFileSync(file, 'utf8').replace(/\r\n/g,'\n');
const signals = {};
for (const match of text.matchAll(/\$var\s+\S+\s+(\d+)\s+(\S+)\s+(\S+)/g)) {
  signals[match[3]] = { width: Number(match[1]), id: match[2] };
}
for (const name of ['count','enable','rst_n','identify_cycle','identify_sampleclock']) {
  if (!signals[name]) throw Error(`Missing capture signal: ${name}`);
}
const values = {};
const samples = [];
const data = text.slice(text.indexOf('$enddefinitions') + '$enddefinitions $end'.length);
for (const block of data.split(/(?=#\d+)/)) {
  let rising = false;
  for (const raw of block.split(/\r?\n/)) {
    const line = raw.trim();
    const vector = line.match(/^b([01]+)\s+(\S+)$/);
    const scalar = line.match(/^([01])(\S+)$/);
    if (vector) values[vector[2]] = parseInt(vector[1],2);
    if (scalar) {
      values[scalar[2]] = Number(scalar[1]);
      if (scalar[2] === signals.identify_sampleclock.id && scalar[1] === '1') rising = true;
    }
  }
  if (rising) {
    const rawCycle = values[signals.identify_cycle.id];
    samples.push({
      count: values[signals.count.id],
      enable: values[signals.enable.id],
      reset: values[signals.rst_n.id],
      cycle: rawCycle >= 2**31 ? rawCycle-2**32 : rawCycle
    });
  }
}
if (samples.length !== 128) throw Error(`Expected 128 samples; found ${samples.length}`);
samples.forEach((sample,index) => {
  if (sample.reset !== 1 || sample.enable !== 1 || !Number.isInteger(sample.count) || sample.count < 0 || sample.count > 15) {
    throw Error(`Unexpected saved capture state at sample ${index}`);
  }
  if (index && (sample.count !== ((samples[index-1].count+1)&15) || sample.cycle !== samples[index-1].cycle+1)) {
    throw Error(`Capture sequence mismatch at sample ${index}`);
  }
});
const width = 1120;
const x = index => 65+index*1000/127;
const y = value => 235-value*10;
const points = [];
samples.forEach((sample,index) => {
  if (index) points.push(`${x(index).toFixed(2)},${y(samples[index-1].count)}`);
  points.push(`${x(index).toFixed(2)},${y(sample.count)}`);
});
const grid = [0,4,8,12,15].map(value =>
  `<line x1="65" y1="${y(value)}" x2="1065" y2="${y(value)}" stroke="#d9e0e7"/><text x="45" y="${y(value)+4}" text-anchor="end">${value}</text>`
).join('');
const ticks = [0,16,32,48,64,80,96,112,127].map(index =>
  `<text x="${x(index).toFixed(2)}" y="260" text-anchor="middle">${index}</text>`
).join('');
const digest = crypto.createHash('sha256').update(text).digest('hex');
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="310" viewBox="0 0 ${width} 310">
<title>Saved Identify no-trigger capture, rendered by sample index</title>
<desc>128 hardware-capture samples. Enable and reset are high; count advances modulo 16. Not an Identify GUI screenshot or a calibrated timing measurement.</desc>
<metadata>source=IICE.vcd; sha256=${digest}</metadata>
<rect width="1120" height="310" fill="#ffffff"/>
<g font-family="monospace" font-size="13" fill="#263445">
<text x="65" y="30" font-size="19">Saved no-trigger capture: count[3:0]</text>
<text x="65" y="53">128 samples | rst_n=1 | enable=1 | modulo-16 increments</text>
${grid}${ticks}<text x="565" y="289" text-anchor="middle">Sample index (not measured time)</text>
</g><polyline points="${points.join(' ')}" fill="none" stroke="#1760a5" stroke-width="2"/>
</svg>\n`;
fs.writeFileSync(path.join(repo,'captures/no-trigger/waveform.svg'),svg);
console.log(`CAPTURE_CHECK_PASS: ${samples.length} samples; cycles ${samples[0].cycle} through ${samples.at(-1).cycle}; count modulo 16`);
console.log('Waveform SVG rendered from the saved VCD; no screenshot or timing measurement fabricated');
