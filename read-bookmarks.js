// read-bookmarks.js
// Reads Zen browser bookmarks from places.sqlite (live, with WAL support).
// Usage: node read-bookmarks.js "toolbar\Work\Versions" ...
// Each argument is a backslash-separated path from the bookmark root.
// Output: JSON array of subtrees in kando-friendly format.

const fs = require('fs');
const path = require('path');
const Database = require('better-sqlite3');

const PROFILE_DIR = path.join(process.env.APPDATA, 'zen', 'Profiles', '9h8zfnfl.Default (release)');

function readBookmarksFromSqlite() {
  const dbPath = path.join(PROFILE_DIR, 'places.sqlite');
  // Copy DB + WAL + SHM to temp to avoid locking issues with open browser
  const tmpPath = path.join(require('os').tmpdir(), 'zen_places_copy.sqlite');
  fs.copyFileSync(dbPath, tmpPath);
  for (const ext of ['-wal', '-shm']) {
    const src = dbPath + ext;
    if (fs.existsSync(src)) fs.copyFileSync(src, tmpPath + ext);
  }

  // better-sqlite3 opens the file natively and reads the WAL automatically
  const db = new Database(tmpPath, { readonly: true });

  const rows = db.prepare(`
    SELECT b.id, b.type, b.parent, b.position, b.title, p.url
    FROM moz_bookmarks b
    LEFT JOIN moz_places p ON b.fk = p.id
    ORDER BY b.parent, b.position
  `).all();

  db.close();
  // Cleanup temp files
  for (const ext of ['', '-wal', '-shm']) {
    try { fs.unlinkSync(tmpPath + ext); } catch {}
  }

  if (!rows.length) return null;

  // Build lookup: parentId -> children[]
  const childrenMap = {};
  const nodeMap = {};
  for (const row of rows) {
    const node = {
      id: row.id, type: row.type, parent: row.parent,
      title: row.title || '', url: row.url || '', children: []
    };
    nodeMap[node.id] = node;
    if (!childrenMap[node.parent]) childrenMap[node.parent] = [];
    childrenMap[node.parent].push(node);
  }

  // Assign children
  for (const [parentId, children] of Object.entries(childrenMap)) {
    if (nodeMap[parentId]) {
      nodeMap[parentId].children = children;
    }
  }

  // Root is id=1, map special folder names
  const specialNames = { 2: 'menu', 3: 'toolbar', 5: 'unfiled', 6: 'mobile' };
  const root = { id: 1, type: 2, title: '', children: childrenMap[1] || [] };
  for (const child of root.children) {
    if (specialNames[child.id]) child.title = specialNames[child.id];
  }

  return root;
}

function findFolder(node, pathParts) {
  if (pathParts.length === 0) return node;
  const target = pathParts[0].toLowerCase();
  for (const child of node.children) {
    if (child.type === 2 && child.title.toLowerCase() === target) {
      return findFolder(child, pathParts.slice(1));
    }
  }
  return null;
}

function toKandoTree(node) {
  if (node.type === 2) {
    const children = node.children
      .filter(c => c.type === 1 || c.type === 2)
      .map(c => toKandoTree(c))
      .filter(Boolean);
    return { type: 'submenu', name: node.title || '(untitled)', children };
  } else if (node.type === 1) {
    return { type: 'uri', name: node.title || '(untitled)', uri: node.url || '' };
  }
}

// --- Main ---
const args = process.argv.slice(2);
if (args.length === 0) {
  console.error('Usage: node read-bookmarks.js "toolbar\\IFOREX\\Versions" ...');
  process.exit(1);
}

const bookmarks = readBookmarksFromSqlite();
if (!bookmarks) {
  console.error('Failed to read bookmarks');
  process.exit(1);
}

const results = [];
const rootContainers = ['menu', 'toolbar', 'unfiled', 'mobile'];

for (const arg of args) {
  const pathParts = arg.split('\\');
  const folder = findFolder(bookmarks, pathParts);
  if (!folder) {
    console.error(`Warning: folder not found: ${arg}`);
    continue;
  }

  const displayParts = pathParts.filter(p => !rootContainers.includes(p.toLowerCase()));

  let tree = toKandoTree(folder);
  for (let i = displayParts.length - 2; i >= 0; i--) {
    tree = { type: 'submenu', name: displayParts[i], children: [tree] };
  }
  results.push(tree);
}

console.log(JSON.stringify(results, null, 2));
