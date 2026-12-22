// Run from web/. Only this disposable checkout contains demo data.
import fs from "node:fs";
import {execFileSync} from "node:child_process";
const read = file => JSON.parse(fs.readFileSync(file, "utf8"));
const run = (cwd, command, ...args) => execFileSync(command, args, {cwd, stdio: "inherit"});
const home = ".runtime";
function checkout(dir, repo, sha) {
  fs.rmSync(dir, {recursive:true, force:true});
  fs.mkdirSync(dir);
  run(dir, "git", "init", "-q");
  run(dir, "git", "fetch", "--depth=1", "https://github.com/" + repo, sha);
  run(dir, "git", "checkout", "--detach", "FETCH_HEAD");
}
checkout(home, "abap2UI5/abap2UI5", read("pins.json").framework);
run(home, "npm", "ci", "--no-audit", "--no-fund");
const copy = (src, dest) => fs.cpSync(src, home + "/src/" + dest, {recursive:true,
  filter: file => !file.endsWith(".testclasses.abap")});
copy("../src", "zz_addon");
copy("fixtures", "zz_browser");
run(home, "npm", "run", "downport");
run(home, "node", "node/setup/downport-fix.mjs", "prepare-transpile");
const config = read(home + "/node/setup/abap_transpile.json");
config.write_unit_tests = false;
config.write_source_map = false;
fs.writeFileSync(home + "/web.json", JSON.stringify(config));
run(home, "npx", "--no-install", "abap_transpile", "web.json");
