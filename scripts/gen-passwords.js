const bcrypt = require('bcryptjs');

async function main() {
  const passwords = [
    { user: 'hazevixv-admin', pass: 'Admin123!' },
    { user: 'vixv',           pass: 'Vixv123!'  },
    { user: 'haze',           pass: 'Haze123!'  },
  ];

  for (const { user, pass } of passwords) {
    const hash = await bcrypt.hash(pass, 10);
    console.log(`${user}|${pass}|${hash}`);
  }
}

main();
