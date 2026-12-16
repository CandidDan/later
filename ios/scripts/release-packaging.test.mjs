import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const root = new URL("../", import.meta.url);
const read = (path, encoding) => readFileSync(new URL(path, root), encoding);
const catalog = "LaterApp/Assets.xcassets/AppIcon.appiconset/";
const sha = "2f2c956bec2753b3878a2f95522b532a199f292dbae35eda3a6647fc6fb2e68c";
const accepted = "Play audio from your saved articles.";
const rejected = "Listen to audio already prepared on this iPhone.";

function verifySource(spec, manifest, load, intent) {
  const laterTarget = spec.split(/^  Later:\s*$/m)[1]?.split(/^  LaterShare:\s*$/m)[0] ?? "";
  assert.match(laterTarget, /^        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon$/m, "Later target must select AppIcon");
  assert.deepEqual(manifest.images, [
    { filename: "AppIcon.png", idiom: "universal", platform: "ios", size: "1024x1024" },
  ]);
  const png = load(catalog + manifest.images[0].filename);
  assert.ok(png, "referenced PNG is missing");
  assert.equal(createHash("sha256").update(png).digest("hex"), sha, "must use the exact processed temporary icon");
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.subarray(12, 16).toString(), "IHDR");
  assert.equal(png.readUInt32BE(16), 1024);
  assert.equal(png.readUInt32BE(20), 1024);
  assert.equal(png[25], 2, "icon must be RGB without an alpha channel");
  assert.ok(intent.includes(`static var description: IntentDescription { "${accepted}" }`));
  assert.ok(!intent.includes(rejected), "rejected description in source");
}

const spec = read("project.yml", "utf8");
const manifest = JSON.parse(read(catalog + "Contents.json", "utf8"));
const intent = read("LaterApp/Services/Siri/PlayLaterIntent.swift", "utf8");

test("Later selects the exact processed icon and Play Later description", () => {
  assert.equal(JSON.parse(read("LaterApp/Assets.xcassets/Contents.json", "utf8")).info.version, 1);
  verifySource(spec, manifest, read, intent);
});

test("packaging source check rejects a missing or different image, unset target, and rejected description", () => {
  assert.throws(() => verifySource(spec, manifest, () => undefined, intent), /PNG is missing/);
  assert.throws(() => verifySource(spec, manifest, () => Buffer.from("not the icon"), intent), /exact processed/);
  assert.throws(() => verifySource(spec.replace("ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon", ""), manifest, read, intent), /must select AppIcon/);
  assert.throws(() => verifySource(spec, manifest, read, intent.replace(accepted, rejected)), /AssertionError/);
});

test("archive check refuses an absent built app", () => {
  const script = fileURLToPath(new URL("./verify-release-packaging.sh", import.meta.url));
  const result = spawnSync("bash", [script, "/nonexistent/Later.xcarchive"], { encoding: "utf8" });
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /release-packaging: .*Info.plist/);
});

test("compiled archive check rejects missing metadata, rejected wording, a wrong icon and a signature", (t) => {
  const root = mkdtempSync(join(tmpdir(), "later-packed-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const helper = fileURLToPath(new URL("./verify-release-packaging.sh", import.meta.url));
  const fixture = String.raw`
from pathlib import Path
import plistlib, struct, sys
app = Path(sys.argv[1]) / sys.argv[2] / "Products" / "Applications" / "Later.app"
app.mkdir(parents=True)
mode = sys.argv[2]
primary = {"CFBundleIconName": "Wrong" if mode == "wrong" else "AppIcon", "CFBundleIconFiles": ["AppIcon60x60"]}
(app / "Info.plist").write_bytes(plistlib.dumps({"CFBundleIcons": {"CFBundlePrimaryIcon": primary}}))
png = bytes.fromhex("89504e470d0a1a0a")
if mode == "cgbi":
    png += bytes.fromhex("0000000443674249500020062cb87766")
png += bytes.fromhex("0000000d49484452") + struct.pack(">II", 120, 120)
(app / "AppIcon60x60@2x.png").write_bytes(png)
if mode != "missing":
    metadata = app / "Metadata.appintents"
    metadata.mkdir()
    text = "PlayLaterIntent Play audio from your saved articles."
    if mode == "rejected":
        text += " Listen to audio already prepared on this iPhone."
    (metadata / "extract.actionsdata").write_text(text)
if mode == "signed":
    (app / "_CodeSignature").mkdir()
`;
  for (const [mode, expected] of [
    ["valid", null],
    ["cgbi", null],
    ["wrong", /compiled primary icon/],
    ["missing", /extract.actionsdata/],
    ["rejected", /rejected intent description/],
    ["signed", /signed app resources/],
  ]) {
    const created = spawnSync("python3", ["-c", fixture, root, mode], { encoding: "utf8" });
    assert.equal(created.status, 0, created.stderr);
    const result = spawnSync("bash", [helper, join(root, mode)], { encoding: "utf8" });
    if (expected) {
      assert.notEqual(result.status, 0, mode);
      assert.match(result.stderr, expected);
    } else {
      assert.equal(result.status, 0, result.stderr);
    }
  }
});
