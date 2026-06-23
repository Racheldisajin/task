/**
 * Fix admin password for Aiven (SSL-enabled) database
 * Run: node scripts/fix-admin-password.js
 */
const bcrypt = require('bcryptjs');
const mysql = require('mysql2/promise');
require('dotenv').config({ path: '.env' });

const NEW_PASSWORD = 'Admin@1234';

async function fixAdminPassword() {
  let conn;
  try {
    console.log('\n🔌 Connecting to Aiven database...');
    console.log(`   Host: ${process.env.DB_HOST}`);
    console.log(`   Port: ${process.env.DB_PORT}`);
    console.log(`   User: ${process.env.DB_USER}`);
    console.log(`   DB:   ${process.env.DB_NAME}\n`);

    conn = await mysql.createConnection({
      host: process.env.DB_HOST,
      port: parseInt(process.env.DB_PORT || '3306'),
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD,
      database: process.env.DB_NAME,
      ssl: { rejectUnauthorized: false }, // required for Aiven
    });

    console.log('✅ Connected!\n');

    // List all users so we can see what's there
    const [users] = await conn.execute(
      'SELECT id, username, is_active, LEFT(password, 10) as pw_preview FROM users'
    );
    console.log('📋 Current users in DB:');
    users.forEach(u =>
      console.log(`   [${u.id}] ${u.username} | active: ${u.is_active} | hash starts: ${u.pw_preview}...`)
    );
    console.log('');

    // Generate new hash
    const hash = await bcrypt.hash(NEW_PASSWORD, 10);
    console.log(`🔐 New hash for "${NEW_PASSWORD}": ${hash.substring(0, 20)}...\n`);

    // Update hazevixv-admin specifically
    const [result] = await conn.execute(
      'UPDATE users SET password = ?, is_active = 1 WHERE username = ?',
      [hash, 'hazevixv-admin']
    );

    if (result.affectedRows > 0) {
      console.log('✅ Password updated for hazevixv-admin!');
    } else {
      console.log('⚠️  hazevixv-admin not found. Showing all usernames again:');
      users.forEach(u => console.log(`   - "${u.username}"`));

      // Try inserting if not found
      console.log('\n🔧 Inserting hazevixv-admin user...');
      await conn.execute(
        `INSERT INTO users (username, password, full_name, role, is_active, created_at, updated_at)
         VALUES (?, ?, 'Haze Admin', 'admin', 1, NOW(), NOW())`,
        ['hazevixv-admin', hash]
      );
      console.log('✅ hazevixv-admin inserted!');
    }

    // Verify
    const [verify] = await conn.execute(
      'SELECT id, username, is_active FROM users WHERE username = ?',
      ['hazevixv-admin']
    );
    console.log('\n✅ Verification:', verify[0]);

    console.log('\n═══════════════════════════════════════');
    console.log('🎉 Done! Login with:');
    console.log(`   Username: hazevixv-admin`);
    console.log(`   Password: ${NEW_PASSWORD}`);
    console.log('═══════════════════════════════════════\n');

  } catch (error) {
    console.error('❌ Error:', error.message);
    process.exit(1);
  } finally {
    if (conn) await conn.end();
  }
}

fixAdminPassword();
