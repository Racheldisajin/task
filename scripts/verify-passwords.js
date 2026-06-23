const bcrypt = require('bcryptjs');

async function main() {
  const tests = [
    { user: 'hazevixv-admin', pass: 'Admin123!', hash: '$2b$10$rqTUJD4lqin66xnjua/tj.HPXerpVakBIcq87VsMM05UJxHlOZXbq' },
    { user: 'vixv',           pass: 'Vixv123!',  hash: '$2b$10$DAismH9za90L76v0L6mQT.KoUsYAXyqU.WdvFjFzSYxr0mSQJxrca' },
    { user: 'haze',           pass: 'Haze123!',  hash: '$2b$10$2DNjEf2j7gsmzcZ7HJeb7.MyMclofBT/GA78spFef7PtdkPMXbbC6' },
  ];

  for (const { user, pass, hash } of tests) {
    const ok = await bcrypt.compare(pass, hash);
    console.log(`${user}: ${ok ? 'OK' : 'FAIL'}`);
  }
}

main();
