// scripts/pre_stdx_install.mjs
import { execFileSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ROOT = path.resolve(__dirname, '..');
// 100MB 压力测试语料以 zip 形式入库，编译前解压出 100MB.txt 供 rawfile 打包
const RAWFILE_DIR = path.join(PROJECT_ROOT, 'entry', 'src', 'main', 'resources', 'rawfile');
const ZIP_PATH = path.join(RAWFILE_DIR, '100MB.zip');
const TARGET_NAME = '100MB.txt';
const TARGET_PATH = path.join(RAWFILE_DIR, TARGET_NAME);
// 临时目录放在 build 下，防止中间产物残留被 restool 打进 rawfile 资源
const TEMP_DIR = path.join(PROJECT_ROOT, 'build', '.pre_stdx_tmp');
const TARGET_TEMP_PATH = path.join(TEMP_DIR, TARGET_NAME);

// 以参数数组方式调用外部命令（不经 shell 解析），路径中的空格或特殊字符不影响执行
function runCommand(command, args) {
  try {
    execFileSync(command, args, { stdio: 'inherit' });
  } catch (error) {
    if (error.code === 'ENOENT') {
      console.error(`Command "${command}" not found. Please install it and re-run.`);
    }
    throw error;
  }
}

// PowerShell 单引号字面量中的单引号需成对转义，防路径特殊字符破坏命令
function psQuote(value) {
  return `'${String(value).replace(/'/g, "''")}'`;
}

function extractZip(zip, destDir) {
  console.log(`Extracting ${path.basename(zip)} ...`);
  if (process.platform === 'win32') {
    runCommand('powershell', ['-NoProfile', '-Command', `Expand-Archive -LiteralPath ${psQuote(zip)} -DestinationPath ${psQuote(destDir)} -Force`]);
  } else {
    runCommand('unzip', ['-o', zip, '-d', destDir]);
  }
}

function findFileRecursively(dir, name) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      const hit = findFileRecursively(full, name);
      if (hit) {
        return hit;
      }
    } else if (entry.isFile() && entry.name === name) {
      return full;
    }
  }
  return null;
}

// 目标已存在且不早于 zip 修改时间时跳过，保证增量构建不重复解压 100MB 语料
function rawfileReady() {
  if (!fs.existsSync(TARGET_PATH)) {
    return false;
  }
  if (!fs.existsSync(ZIP_PATH)) {
    return true;
  }
  return fs.statSync(TARGET_PATH).mtimeMs >= fs.statSync(ZIP_PATH).mtimeMs;
}

function main() {
  if (!fs.existsSync(ZIP_PATH) || fs.statSync(ZIP_PATH).size === 0) {
    throw new Error(`zip corpus missing or empty: ${ZIP_PATH}`);
  }
  if (rawfileReady()) {
    console.log(`${TARGET_PATH} already exists and is up to date, skipping.`);
    return;
  }
  fs.rmSync(TEMP_DIR, { recursive: true, force: true });
  fs.mkdirSync(TEMP_DIR, { recursive: true });
  try {
    extractZip(ZIP_PATH, TEMP_DIR);
    const extracted = findFileRecursively(TEMP_DIR, TARGET_NAME);
    if (!extracted) {
      const topEntries = fs.readdirSync(TEMP_DIR).join(', ');
      throw new Error(`${TARGET_NAME} not found in ${path.basename(ZIP_PATH)} (top-level entries: ${topEntries || 'empty zip'})`);
    }
    if (fs.statSync(extracted).size === 0) {
      throw new Error(`extracted ${TARGET_NAME} is empty`);
    }
    // 先落临时文件再原子替换，中断不会在 rawfile 留下半截文件
    fs.copyFileSync(extracted, TARGET_TEMP_PATH);
    fs.mkdirSync(RAWFILE_DIR, { recursive: true });
    fs.renameSync(TARGET_TEMP_PATH, TARGET_PATH);
    console.log(`${TARGET_NAME} extracted successfully (${fs.statSync(TARGET_PATH).size} bytes).`);
  } finally {
    fs.rmSync(TEMP_DIR, { recursive: true, force: true });
  }
}

try {
  main();
} catch (error) {
  console.error(`rawfile corpus extract failed: ${error.message}`);
  process.exit(1);
}