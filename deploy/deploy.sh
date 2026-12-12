#!/usr/bin/env bash
# Deploy king777.uk from GitHub main. Run by the GitHub workflow (.github/workflows/deploy.yml), whose SSH key
# can run nothing but this script (see /root/.ssh/authorized_keys), or by hand. The app runs as user king777,
# so files are handed back to it after every update.
# Backs up the database, updates the code, installs packages only when package.json changed, restarts the
# app, and goes back to the previous code if the site does not answer afterwards.
set -euo pipefail
SITE=/var/www/king777.uk
APP=$SITE/app
export PATH=$PATH:/usr/local/bin:/usr/bin
exec > >(tee -a /var/log/king777-deploy.log) 2>&1

exec 9>/var/lock/king777-deploy.lock
flock -w 300 9 || { echo "another deploy is still running"; exit 1; }

cd "$APP"
PREV=$(git rev-parse HEAD)
PKG_BEFORE=$(sha1sum package.json | cut -d" " -f1)
git fetch -q origin main
NEXT=$(git rev-parse origin/main)
echo "$(date -Is) deploy: $(git rev-parse --short "$PREV") -> $(git rev-parse --short "$NEXT")"
if [ "$PREV" = "$NEXT" ] && [ -z "$(git status --porcelain --untracked-files=no)" ]; then
  echo "already up to date, nothing to deploy"; exit 0
fi

# Only docs or deploy files changed: update the checkout, no restart needed.
CHANGED=$(git diff --name-only "$PREV" "$NEXT" | grep -vE "^(deploy/|\.github/|workflows/)|\.md$" || true)
if [ "$PREV" != "$NEXT" ] && [ -z "$CHANGED" ]; then
  git reset -q --hard "$NEXT" && chown -R king777:king777 "$APP"
  echo "$(date -Is) only docs/deploy files changed, updated to $(git log -1 --format="%h %s") without a restart"; exit 0
fi

# 1. Back up the database (pre-deploy copies are kept 14 days)
OUT=$SITE/backups/pre-deploy-$(date +%Y%m%d-%H%M%S)-$(git rev-parse --short "$NEXT").db
( umask 077
  python3 - "$SITE/data/site.db" "$OUT" <<PY
import sqlite3, sys
s = sqlite3.connect(sys.argv[1]); d = sqlite3.connect(sys.argv[2]); s.backup(d); d.close(); s.close()
PY
  gzip "$OUT" )
find "$SITE/backups" -name "pre-deploy-*.db.gz" -mtime +14 -delete
echo "database backed up to $OUT.gz"

install_if_changed() {
  if [ "$(sha1sum package.json | cut -d" " -f1)" != "$PKG_BEFORE" ]; then npm install --no-audit --no-fund; fi
}
site_ok() {
  for _ in $(seq 1 20); do
    [ "$(curl -s -o /dev/null -m 5 -w "%{http_code}" http://127.0.0.1:3000/)" = 200 ] && return 0
    sleep 1
  done
  return 1
}

# 2. Update the code and restart
git reset -q --hard "$NEXT"
install_if_changed
chown -R king777:king777 "$APP"
pm2 restart king777 >/dev/null

# 3. Check, and go back if the site does not answer
if site_ok; then
  echo "$(date -Is) deployed $(git log -1 --format="%h %s")"
else
  echo "$(date -Is) site did not answer after deploy, going back to $(git rev-parse --short "$PREV")"
  pm2 logs king777 --lines 30 --nostream || true
  git reset -q --hard "$PREV"
  install_if_changed
  chown -R king777:king777 "$APP"
  pm2 restart king777 >/dev/null
  site_ok && echo "previous code is running again" || echo "WARNING: site still not answering"
  exit 1
fi
