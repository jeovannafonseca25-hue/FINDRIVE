// FINDRIVE mock API: json-server + json-server-auth.
// Data lives in db.json (created from db.seed.json on first run) so every
// login, register and update survives server restarts.
const fs = require('fs');
const path = require('path');
const jsonServer = require('json-server');
const auth = require('json-server-auth');
const jwt = require('jsonwebtoken');
const authConstants = require('json-server-auth/dist/constants');

// json-server-auth signs tokens for 1h, so an app left open for a while
// starts failing with "jwt expired". A week is enough for a mock.
authConstants.JWT_EXPIRES_IN = '7d';
const { JWT_SECRET_KEY } = authConstants;

const PORT = Number(process.env.PORT) || 3000;
const DB_FILE = path.join(__dirname, 'db.json');
const SEED_FILE = path.join(__dirname, 'db.seed.json');

if (process.argv.includes('--reset') || !fs.existsSync(DB_FILE)) {
  fs.copyFileSync(SEED_FILE, DB_FILE);
  console.log('db.json created from db.seed.json');
}

// json-server only creates routes for collections present at start-up, so
// collections added in newer versions must exist before the router is built.
{
  const raw = JSON.parse(fs.readFileSync(DB_FILE, 'utf8'));
  if (!raw.expenses) {
    raw.expenses = [];
    fs.writeFileSync(DB_FILE, JSON.stringify(raw, null, 2));
  }
}

const app = jsonServer.create();
const router = jsonServer.router(DB_FILE);
app.db = router.db; // required by json-server-auth

const seed = JSON.parse(fs.readFileSync(SEED_FILE, 'utf8'));
const TEMPLATE_USER = 1;

// 600: only the owner (userId) reads/writes. 444: public read-only.
const rules = auth.rewriter({
  users: 600,
  vehicles: 600,
  goals: 600,
  shifts: 600,
  maintenance: 600,
  alerts: 600,
  expenses: 600,
  smartShifts: 444,
});

const sum = (list, category) =>
  list
    .filter((e) => e.category === category)
    .reduce((total, e) => total + e.amount, 0);

/** Copies the template fixed expenses to a driver and syncs the goal. */
function seedExpenses(userId) {
  const db = router.db;
  const templates = seed.expenses.filter((e) => e.userId === TEMPLATE_USER);
  for (const t of templates) {
    const { id, ...rest } = t;
    db.get('expenses').insert({ ...rest, userId }).write();
  }
  const mine = db.get('expenses').filter({ userId }).value();
  db.get('goals')
    .find({ userId })
    .assign({
      householdFixedCosts: sum(mine, 'home'),
      vehicleFixedCosts: sum(mine, 'vehicle'),
    })
    .write();
}

// Default data for a driver who just signed up, so every screen has
// something to show and to edit.
function seedNewDriver(userId) {
  const db = router.db;
  if (db.get('vehicles').find({ userId }).value()) return;
  for (const collection of ['vehicles', 'goals', 'maintenance']) {
    const { id, ...template } = seed[collection][0];
    db.get(collection)
      .insert({ ...template, userId })
      .write();
  }
  seedExpenses(userId);
  db.get('shifts')
    .insert({
      userId,
      isOnline: false,
      startedAt: new Date().toISOString(),
      endedAt: null,
      breakStart: null,
      breakMinutes: 0,
      onlineDurationSeconds: 0,
      grossEarned: 0,
      fuelSpent: 0,
      kmDriven: 0,
      ridesCompleted: 0,
      cpkRate: 0.16,
    })
    .write();
}

// Brings an older db.json up to date without losing anything.
function migrate() {
  const db = router.db;
  if (!db.has('expenses').value()) db.set('expenses', []).write();
  db.get('vehicles')
    .filter((v) => !v.type)
    .each((v) => {
      v.type = 'combustion';
      v.category = 'x';
    })
    .value();
  db.get('goals')
    .filter((g) => g.ridesPerHour === undefined)
    .each((g) => {
      g.ridesPerHour = 2.0;
      g.ridesAverageTicket = 18.0;
    })
    .value();
  db.write();
  for (const user of db.get('users').value()) {
    const hasExpenses = db.get('expenses').find({ userId: user.id }).value();
    if (!hasExpenses) seedExpenses(user.id);
  }
}
migrate();

app.post('/register', (req, res, next) => {
  res.on('finish', () => {
    if (res.statusCode !== 201) return;
    const user = router.db
      .get('users')
      .find({ email: req.body.email })
      .value();
    if (user) seedNewDriver(user.id);
  });
  next();
});

app.use(jsonServer.defaults());

// json-server-auth's 600 rule protects /expenses/1 but not list queries such
// as /expenses?userId=1. Pin every list of an owner-only collection to the
// logged-in driver so nobody can read someone else's data.
const OWNED = ['vehicles', 'goals', 'shifts', 'maintenance', 'alerts', 'expenses'];
app.use((req, res, next) => {
  const collection = req.path.split('/')[1];
  const isList = req.path.split('/').filter(Boolean).length === 1;
  if (req.method !== 'GET' || !isList || !OWNED.includes(collection)) {
    return next();
  }
  const token = (req.headers.authorization || '').replace(/^Bearer /, '');
  try {
    const { sub } = jwt.verify(token, JWT_SECRET_KEY);
    const params = new URLSearchParams(req.url.split('?')[1] || '');
    params.set('userId', String(sub));
    req.url = `${req.path}?${params}`;
    req.query = Object.fromEntries(params);
    return next();
  } catch {
    return res.status(401).jsonp('Missing or invalid token');
  }
});

app.use(rules);
app.use(auth);
app.use(router);

app.listen(PORT, '0.0.0.0', () => {
  console.log(`FINDRIVE mock API on http://localhost:${PORT}`);
  console.log('Android emulator: http://10.0.2.2:' + PORT);
  console.log('Test login: carlos@findrive.dev / 123456');
});
