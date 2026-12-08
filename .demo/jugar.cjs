const { spawn } = require('node:child_process');
const { createInterface } = require('node:readline');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const bin = path.join(__dirname, 'bin');
const env = { ...process.env, LOG: 'info', PATH: bin + path.delimiter + process.env.PATH };
const options = { cwd: root, env, windowsHide: true };
const server = spawn(path.join(bin, 'hurrycurry-server.exe'), [
  '--listen', '127.0.0.1:0', '--data-dir', 'data', '--skip-voting',
], { ...options, stdio: ['ignore', 'ignore', 'pipe'] });

let client;
let closing = false;
function close(code) {
  if (closing) return;
  closing = true;
  process.exitCode = code;
  client?.kill();
  server.kill();
}
function fail(error) {
  console.error(error.message);
  close(1);
}
server.on('error', fail);
server.on('exit', () => {
  if (!closing) fail(new Error('El servidor local se ha cerrado.'));
});
process.on('SIGINT', () => close(0));
process.on('SIGTERM', () => close(0));

createInterface({ input: server.stderr }).on('line', line => {
  console.log(line);
  const address = line.match(/Listening for websockets on (127\.0\.0\.1:\d+)/);
  if (!address || client || closing) return;
  client = spawn(path.join(__dirname, 'godot', 'Godot_v4.7-stable_win64.exe'), [
    '--path', 'client', '--', 'ws://' + address[1], '--join-command', '/start cafe_tostadas --bot simple',
  ], { ...options, windowsHide: false, stdio: 'ignore' });
  client.on('error', fail);
  client.on('exit', code => close(code ?? 1));
});
