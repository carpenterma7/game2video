/**
 * ensure-cjs.cjs - 确保 dist-electron 按 CommonJS 解析 / Ensure dist-electron is parsed as CommonJS
 *
 * 中文：package.json 设了 "type":"module"，但 electron/tsconfig.json 编译输出 CommonJS 语法
 *      （exports/require）。在 dist-electron/ 放一个 {"type":"commonjs"} 的 package.json，
 *      让 Node/Electron 按 CommonJS 加载这些 .js 文件，避免 "exports is not defined" 错误。
 * English: package.json sets "type":"module", but electron/tsconfig.json compiles to CommonJS
 *          (exports/require). Placing {"type":"commonjs"} in dist-electron/ makes Node/Electron
 *          load these .js files as CommonJS, avoiding "exports is not defined" errors.
 */
const fs = require('fs')
const path = require('path')

const target = path.join(__dirname, '..', 'dist-electron', 'package.json')
fs.writeFileSync(target, '{\n  "type": "commonjs"\n}\n')
console.log('[ensure-cjs] wrote', target)
