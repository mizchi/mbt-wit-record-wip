.DEFAULT_GOAL := build
.PHONY: build run regenerate

WIT_BINDGEN ?= wit-bindgen
JCO := npx --yes --package=@bytecodealliance/jco@1.15.4 -- jco
CORE_WASM := _build/wasm/release/build/gen/gen.wasm

build:
	moon build --target wasm --release
	wasm-tools component embed wit $(CORE_WASM) --world app --encoding utf16 -o _build/gen-wit.wasm
	wasm-tools component new _build/gen-wit.wasm -o _build/gen-component.wasm
	wasm-tools validate _build/gen-component.wasm
	$(JCO) transpile _build/gen-component.wasm --name gen -o out

run: build
	node --input-type=module -e 'import assert from "node:assert/strict"; import { add } from "./out/gen.js"; const point = add({ x: 1, y: 2 }, { x: 3, y: 4 }); assert.deepEqual(point, { x: 4, y: 6 }); console.log(point);'

regenerate:
	@set -eu; \
	  generated=$$(mktemp -d); \
	  trap 'rm -rf -- "$$generated"' EXIT; \
	  $(WIT_BINDGEN) moonbit --out-dir "$$generated" --project-name local/demo --ignore-module-file --derive-debug --derive-eq wit; \
	  rm "$$generated/gen/world/app/top.mbt"; \
	  find "$$generated" -name '*.mbt' -exec node -e 'const fs = require("node:fs"); for (const file of process.argv.slice(1)) fs.writeFileSync(file, fs.readFileSync(file, "utf8").trimEnd() + "\n");' {} +; \
	  cp -R "$$generated/gen" "$$generated/world" .
