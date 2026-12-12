# king777.uk on the VPS

The files in this folder are copies of `/var/www/king777.uk/server/` on the VPS. The server copies are the
ones in use: when you change one, change it in both places.

```
/var/www/king777.uk/
  app/       this repo. Every push to main is deployed here by server/deploy.sh (see Deploying).
  data/      site.db (SQLite, with its -wal and -shm files) and softapi_state.json. Not in git.
  .env       settings. app/.env is a link to it.
  server/    nginx.conf, pm2.config.cjs, deploy.sh, backup.sh (copied here)
  backups/   nightly site-YYYY-MM-DD.db.gz and pre-deploy-*.db.gz, each kept 14 days
```

| File | What it does on the server |
|---|---|
| nginx.conf | Linked into /etc/nginx/sites-enabled/king777.uk. Serves king777.uk, www.king777.uk and app.king777.uk over HTTPS (certbot) and proxies everything to port 3000. |
| pm2.config.cjs | PM2 process `king777`: port 3000, `SQLITE_DB_PATH=/var/www/king777.uk/data/site.db`, run as the system user `king777`, which owns app/, data/ and .env. `pm2 restart king777` keeps these settings. |
| deploy.sh | Backs up the database, moves `app/` to `origin/main`, runs `npm install` only when package.json changed, hands the files back to user `king777`, restarts the app, and goes back to the previous code if the site does not answer on port 3000. A push that changes only docs, `deploy/` or the workflows updates the checkout without a restart. Log: /var/log/king777-deploy.log. |
| backup.sh | Run nightly at 02:30 UTC by /etc/cron.d/site-backups. |

The repo's own `ecosystem.config.cjs` has no `SQLITE_DB_PATH`, so starting PM2 from it would open an empty
database in `app/data_store/`. Start or restore the app with:

```
pm2 start /var/www/king777.uk/server/pm2.config.cjs && pm2 save
```

## Deploying

`.github/workflows/deploy.yml` runs on every push to main. It connects over SSH with the repo secrets
`VPS_HOST`, `VPS_USERNAME` (root) and `VPS_SSH_KEY`. The server only lets that key run `server/deploy.sh`
(a `command=` entry in /root/.ssh/authorized_keys), so the key cannot be used for anything else.

To deploy by hand on the server: `/var/www/king777.uk/server/deploy.sh`

## Moving to another server

1. Stop the app (`pm2 stop king777`) so site.db and its -wal and -shm files are copied together.
2. Copy the whole `/var/www/king777.uk` folder to the new server.
3. Create the `king777` user (`useradd --system --user-group --no-create-home --shell /usr/sbin/nologin king777`)
   and give it app/, data/ and .env. Link `server/nginx.conf` into `/etc/nginx/sites-enabled/`, issue certificates with certbot, and start
   PM2 from `server/pm2.config.cjs`.
4. Copy the `king777-github-deploy` line from /root/.ssh/authorized_keys to the new server.
5. Point the DNS records at the new server and update the `VPS_HOST` secret.
