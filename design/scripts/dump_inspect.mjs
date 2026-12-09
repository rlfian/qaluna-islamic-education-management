import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const LAUNCHER = "C:\\Users\\Robby Hertansyah\\FigCraft\\figcraft-mcp-launcher.mjs";
const SCRATCH = "C:\\Users\\Robby Hertansyah\\.gemini\\antigravity\\brain\\b62dc365-9d51-4a24-b97b-2830547df142\\scratch";

const p = spawn("node", [LAUNCHER, "8080"], { stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
let msgId = 0;
const pending = new Map();
p.stdout.on("data", (d) => {
  buf += d.toString();
  const lines = buf.split("\n");
  buf = lines.pop();
  for (const line of lines) {
    if (!line.trim()) continue;
    const msg = JSON.parse(line);
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) reject(new Error(JSON.stringify(msg.error)));
      else resolve(msg.result);
    }
  }
});
function callRpc(method, params) {
  const id = ++msgId;
  return new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject });
    p.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
  });
}
function callTool(name, args) {
  return callRpc("tools/call", { name, arguments: args }).then((res) => {
    if (res.isError) throw new Error(`${name} failed: ${res.content?.[0]?.text}`);
    return res.content[0].text;
  });
}

try {
  await callRpc("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "dump", version: "1" } });
  p.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");

  const pages = JSON.parse(await callTool("run_command", { command: "page.list", params: {} }));
  const docs = [];
  for (let i = 0; i < pages.length; i++) {
    await callTool("run_command", { command: "page.select", params: { index: i } });
    const raw = await callTool("inspect_document", { depth: 8 });
    const parsed = JSON.parse(raw);
    const outPath = path.join(SCRATCH, `inspect_page_${i}.json`);
    fs.writeFileSync(outPath, JSON.stringify(parsed, null, 2));
    docs.push({ page: pages[i].name, path: outPath });
  }
  console.log("DUMP_OK:", JSON.stringify(docs));
  p.kill();
  process.exit(0);
} catch (e) {
  console.error("DUMP_ERR:", e);
  p.kill();
  process.exit(1);
}
