#!/usr/bin/env node
// Checks cloudradial-endpoint-tokens.yml:  node endpoint-names-token/src/test.js
// The workflow has no build script. After editing src/settings.ps1, copy it into the node-settings step.
// js-yaml: set JS_YAML_PATH, or install it where node can find it. Needs pwsh for the settings harness.
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const yaml = require(process.env.JS_YAML_PATH || 'js-yaml');

const ROOT = path.resolve(__dirname, '..');
const read = (f) => fs.readFileSync(path.join(ROOT, f), 'utf8').replace(/\r\n/g, '\n');
let pass = 0, fail = 0;
function ok(cond, name) { if (cond) { pass++; } else { fail++; console.log(`FAIL ${name}`); } }

const text = read('cloudradial-endpoint-tokens.yml');
const d = yaml.load(text).definition;
const by = Object.fromEntries(d.activities.map((a) => [a.id, a]));
const next = (id, handle) => d.connections.filter((c) => c.source === id && c.sourceHandle === handle).map((c) => c.target).join();

ok(!/nodes\.start\.output/.test(text), "nothing binds the Start step's output");
ok(d.startActivityId === 'start' && by.start.properties.webhookEnabled === false, 'start step, webhook off');
ok(d.connections.every((c) => by[c.source] && by[c.target]), 'connections resolve');
ok([...text.matchAll(/nodes\.([\w-]+)\.output/g)].every((m) => by[m[1]]), 'every binding names a real step');

const s = by['node-settings'];
ok(s && s.type === 'powershell-script' && s.properties.parameters.length === 0 && !s.properties.script.includes('{{'), 'settings step is unbound');
ok(s && s.properties.script.trim() === read('src/settings.ps1').trim(), 'settings step matches src/settings.ps1');
ok(next('start', null) === 'node-settings' && next('node-settings', null) === 'resolve-token-name', 'settings step runs first');
ok(by['resolve-token-name'].properties.parameters[0].expression === '{{ nodes.node-settings.output.tokenName }}', 'token name comes from settings');

// The write gate: one exact rule, and the only way into the write step.
const c = by['check-write-approval'];
ok(JSON.stringify(c.properties.rules) === JSON.stringify([{ left: '{{ nodes.node-settings.output.approvedToWrite }}', operator: 'equals', right: 'yes' }]), 'gate needs exactly yes');
ok(next('check-write-approval', 'true') === 'write-company-tokens' && next('check-write-approval', 'false') === 'end-no-write', 'gate branches');
ok(d.connections.filter((x) => x.target === 'write-company-tokens').length === 1, 'write step is reached only through the gate');

for (const a of d.activities.filter((x) => x.type === 'powershell-script')) {
  try {
    execFileSync('pwsh', ['-NoProfile', '-File', path.join(__dirname, 'test-parse.ps1')], { input: a.properties.script, encoding: 'utf8' });
    ok(true, `${a.id} parses`);
  } catch (e) { ok(false, `${a.id} parses: ${e.stdout || e.message}`); }
}

try {
  const out = execFileSync('pwsh', ['-NoProfile', '-File', path.join(__dirname, 'test-settings.ps1')], { encoding: 'utf8' });
  const m = out.match(/(\d+) passed, 0 failed/);
  ok(m, 'settings.ps1 harness');
  if (m) pass += Number(m[1]);
} catch (e) { ok(false, `settings.ps1 harness: ${e.stdout || e.message}`); }

console.log(`${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
