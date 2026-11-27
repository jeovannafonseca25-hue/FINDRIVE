// FINDRIVE mock API: json-server + json-server-auth.
// Data lives in db.json (created from db.seed.json on first run) so every
// login, register and update survives server restarts.
const fs = require('fs');
const path = require('path');
const jsonServer = require('json-server');
const auth = require('json-server-auth');

const PORT = Number(process.env.PORT) || 3000;
const DB_FILE = path.join(__dirname, 'db.json');
const SEED_FILE = path.join(__dirname, 'db.seed.json');

if (process.argv.includes('--reset') || !fs.existsSync(DB_FILE)) {
  fs.copyFileSync(SEED_FILE, DB_FILE);
  console.log('db.json created from db.seed.json');
}

const app = jsonServer.create();
const router = jsonServer.router(DB_FILE);
app.db = router.db; // required by json-server-auth

// 600: only the owner (userId) reads/writes. 444: public read-only.
const rules = auth.rewriter({
  users: 600,
  vehicles: 600,
  goals: 600,
  shifts: 600,
  maintenance: 600,
  alerts: 600,
  smartShifts: 444,
});

// Default data for a driver who just signed up, so every screen has
// something to show and to edit.
function seedNewDriver(userId) {
  const db = router.db;
  if (db.get('vehicles').find({ userId }).value()) return;
  const seed = JSON.parse(fs.readFileSync(SEED_FILE, 'utf8'));
  for (const collection of ['vehicles', 'goals', 'maintenance']) {
    const template = { ...seed[collection][0] };
    delete template.id;
    db.get(collection)
      .insert({ ...template, userId })
      .write();
  }
  db.get('shifts')
    .insert({
      userId,
      isOnline: false,
      startedAt: new Date().toISOString(),
      onlineDurationSeconds: 0,
      grossEarned: 0,
      fuelSpent: 0,
      kmDriven: 0,
      ridesCompleted: 0,
      cpkRate: 0.16,
    })
    .write();
}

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
app.use(rules);
app.use(auth);
app.use(router);

app.listen(PORT, '0.0.0.0', () => {
  console.log(`FINDRIVE mock API on http://localhost:${PORT}`);
  console.log('Android emulator: http://10.0.2.2:' + PORT);
  console.log('Test login: carlos@findrive.dev / 123456');
});
