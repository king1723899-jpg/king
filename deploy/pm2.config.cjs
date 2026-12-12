// PM2 process for king777.uk. Start with: pm2 start /var/www/king777.uk/server/pm2.config.cjs
// The GitHub workflow (.github/workflows/deploy.yml) only runs `pm2 restart king777`, which keeps these settings.
module.exports = {
  apps: [
    {
      name: "king777",
      cwd: "/var/www/king777.uk/app",
      script: "server.js",
      env: {
        NODE_ENV: "production",
        HOST: "0.0.0.0",
        PORT: 3000,
        SQLITE_DB_PATH: "/var/www/king777.uk/data/site.db",
      },
    },
  ],
};
