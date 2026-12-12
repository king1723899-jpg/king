# king777.uk on the VPS

The files in this folder are copies of `/var/www/king777.uk/server/` on the VPS. The server copies are the
ones in use: when you change one, change it in both places.

```
/var/www/king777.uk/
  app/       this repo. GitHub Actions (.github/workflows/deploy.yml) deploys main here on every push.
  data/      site.db (SQLite, with its -wal and -shm files) and softapi_state.json. Not in git.
  .env       settings. app/.env is a link to it.
  server/    nginx.conf, pm2.config.cjs, backup.sh (copied here)
  backups/   nightly site-YYYY-MM-DD.db.gz, kept 14 days
```

| File | What it does on the server |
|---|---|
| nginx.conf | Linked into /etc/nginx/sites-enabled/king777.uk. Serves king777.uk, www.king777.uk and app.king777.uk over HTTPS (certbot) and proxies everything to port 3000. |
| pm2.config.cjs | PM2 process `king777`: port 3000, `SQLITE_DB_PATH=/var/www/king777.uk/data/site.db`. The workflow only runs `pm2 restart king777`, which keeps these settings. |
| backup.sh | Run nightly at 02:30 UTC by /etc/cron.d/site-backups. |

The repo's own `ecosystem.config.cjs` has no `SQLITE_DB_PATH`, so starting PM2 from it would open an empty
database in `app/data_store/`. Start or restore the app with:

```
pm2 start /var/www/king777.uk/server/pm2.config.cjs && pm2 save
```

## Moving to another server

1. Stop the app (`pm2 stop king777`) so site.db and its -wal and -shm files are copied together.
2. Copy the whole `/var/www/king777.uk` folder to the new server.
3. Link `server/nginx.conf` into `/etc/nginx/sites-enabled/`, issue certificates with certbot, and start
   PM2 from `server/pm2.config.cjs`.
4. Point the DNS records at the new server and update the `VPS_HOST` secret used by the GitHub workflow.
