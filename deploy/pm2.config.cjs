// PM2 process for king777.uk. Start with: pm2 start /var/www/king777.uk/server/pm2.config.cjs
// Runs as the system user "king777" (no login shell), which owns app/, data/ and .env. PM2 itself runs as root.
// server/deploy.sh only runs "pm2 restart king777", which keeps these settings.
module.exports = {
  apps: [
    {
      name: "king777",
      cwd: "/var/www/king777.uk/app",
      script: "server.js",
      uid: "king777",
      gid: "king777",
      env: {
        NODE_ENV: "production",
        HOST: "0.0.0.0",
        PORT: 3000,
        SQLITE_DB_PATH: "/var/www/king777.uk/data/site.db",
        HOME: "/var/www/king777.uk",
        USER: "king777",
      },
    },
  ],
};
