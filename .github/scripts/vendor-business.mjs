#!/usr/bin/env node
/*
 * vendor-business - the billing contract of abap-util/business-api, trimmed
 * to what the mapper needs, under the name of this repository.
 *
 * The mapper reads a billing document through the interface business-api
 * declares for it (zabaputil_if_bus_sd_bill). abapGit has no dependencies,
 * so this repository carries a copy:
 *
 *   zabaputil_if_bus_sd_bill -> zabapdoc_if_adoc_sap_bill (trimmed)
 *
 * The copy holds the methods .github/business-api.json lists ("members") and
 * every type their signatures name, in turn, until nothing is added. A word
 * that is the name of a member counts, wherever it stands: the copy may hold
 * a type too many, never one too few. business-api stays the master: a change
 * is made there and taken over with this script.
 *
 *   node .github/scripts/vendor-business.mjs <business-api checkout>           write the copy
 *   node .github/scripts/vendor-business.mjs <business-api checkout> --check   compare, write nothing
 *
 * business-api is not public, so no workflow can run the comparison: run
 * --check by hand against the commit of the manifest before changing it.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const manifest = JSON.parse(fs.readFileSync(path.join(ROOT, '.github', 'business-api.json'), 'utf8'));
const args = process.argv.slice(2);
const check = args.includes('--check');
const master = args.find((a) => a !== '--check');
if (!master || !manifest.copies.every((c) => fs.existsSync(path.join(master, c.master)))) {
  console.error('usage: node .github/scripts/vendor-business.mjs <business-api checkout> [--check]');
  process.exit(2);
}

const rename = (text) => manifest.rename.reduce(
  (acc, [to, from]) => acc.replaceAll(from, to).replaceAll(from.toUpperCase(), to.toUpperCase()), text);

// the code of a line: no comment, the literals blanked - where a statement ends
function code(line) {
  if (/^\s*\*/.test(line)) return '';
  let out = '';
  let quote = null;
  for (const ch of line) {
    if (quote) {
      if (ch === quote) quote = null;
      out += ' ';
    } else if (ch === '`' || ch === "'" || ch === '|') {
      quote = ch;
      out += ' ';
    } else if (ch === '"') {
      break;
    } else {
      out += ch;
    }
  }
  return out;
}

const words = (text) => new Set(text.toLowerCase().match(/[a-z_][a-z0-9_]*/g) ?? []);

// the name a statement of the interface declares
function declared(statement) {
  const text = statement.map(code).join(' ').toLowerCase().replace(/\s+/g, ' ').trim();
  const m = /^(class-methods|methods|types|constants|data|class-data)\b:?\s*(.*)$/.exec(text);
  if (!m) return null;
  const begin = /begin of ([a-z_][a-z0-9_]*)/.exec(m[2]);
  return begin ? begin[1] : /^([a-z_][a-z0-9_]*)/.exec(m[2])?.[1] ?? null;
}

function trim(source, members) {
  const lines = source.replace(/\n$/, '').split('\n');
  const first = lines.findIndex((l) => /^\s*PUBLIC\s*\./i.test(l)) + 1;
  const last = lines.findIndex((l) => /^ENDINTERFACE\./i.test(l));
  if (first === 0 || last < 0) throw new Error('not an interface: no PUBLIC. or ENDINTERFACE.');

  // the body in chunks: a statement with the comments and blank lines before it
  const chunks = [];
  let pending = [];
  let open = false;
  for (const line of lines.slice(first, last)) {
    pending.push(line);
    const c = code(line).trim();
    if (c) open = true;
    if (open && c.endsWith('.')) {
      chunks.push({ lines: pending, name: declared(pending.filter((l) => code(l).trim())) });
      pending = [];
      open = false;
    }
  }
  const byName = new Map(chunks.filter((c) => c.name).map((c) => [c.name, c]));
  const missing = members.filter((m) => !byName.has(m));
  if (missing.length) throw new Error(`the master has no ${missing.join(', ')}`);

  const keep = new Set();
  const queue = [...members];
  while (queue.length) {
    const name = queue.pop();
    if (keep.has(name)) continue;
    keep.add(name);
    // the comments of a chunk name nothing: only its code counts
    for (const word of words(byName.get(name).lines.map(code).join('\n'))) {
      if (!keep.has(word) && byName.has(word)) queue.push(word);
    }
  }
  const foreign = [...keep].flatMap((name) =>
    byName.get(name).lines.map(code).join('\n').match(/zabaputil_[a-z0-9_]+/gi) ?? []);
  if (foreign.length) throw new Error(`a kept member names ${[...new Set(foreign)].join(', ')}: not part of the copy`);

  const note = [
    '',
    '    " A copy of the billing contract of business-api, under the name of this',
    '    " repository and trimmed to the members the mapper uses: '
      + `${members.join(', ')}.`,
    '    " origin: https://github.com/abap-util/business-api',
    '    " license: MIT. Never edited here - see .github/scripts/vendor-business.mjs.',
  ];
  const body = chunks.filter((c) => c.name && keep.has(c.name)).flatMap((c) => c.lines);
  const text = [...lines.slice(0, first), ...note, ...body, '', ...lines.slice(last)].join('\n');
  return { text: `${text.replace(/\n(\s*\n){2,}/g, '\n\n')}\n`, kept: keep.size, of: byName.size };
}

let different = 0;
for (const copy of manifest.copies) {
  const { text, kept, of } = trim(fs.readFileSync(path.join(master, copy.master), 'utf8'), copy.members);
  const files = [
    [copy.copy, rename(text)],
    [copy.copy.replace(/\.abap$/, '.xml'),
      rename(fs.readFileSync(path.join(master, copy.master.replace(/\.abap$/, '.xml')), 'utf8'))],
  ];
  for (const [file, content] of files) {
    const target = path.join(ROOT, file);
    if (check) {
      if (!fs.existsSync(target) || fs.readFileSync(target, 'utf8') !== content) {
        console.error(`vendor-business: ${file} differs from the master`);
        different++;
      }
    } else {
      fs.writeFileSync(target, content);
    }
  }
  console.log(`vendor-business: ${copy.copy} - ${kept} members of ${of}`);
}
process.exit(different ? 1 : 0);
