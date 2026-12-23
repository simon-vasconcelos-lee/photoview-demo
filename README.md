# Photoview demo, hosted by Simafri

This repository holds everything that deploys and resets the community-hosted Photoview demo at
[https://photoview.demo.simafri.com](https://photoview.demo.simafri.com) (login `demo` / `demo1234`).

The demo is run by [Simafri](https://www.simafri.com/en/managed-vps/), not by the Photoview maintainers.
These files are published so that anyone can see exactly what runs behind it.

## What runs

- `photoview/compose.yml`: the official `photoview/photoview:master` image, SQLite, face recognition and video
  encoding turned off, 512 MB of memory. The photos are mounted read-only.
- `photoview/seed.sh`: creates the admin account (random password, never published), the `demo` user with
  `/photos` as its root path, then starts a scan.
- `photoview/CREDITS.txt`: the 57 sample photos, all public domain or CC0, from Wikimedia Commons, with their authors
  and source pages. The photo files themselves sit next to `compose.yml` on the server (`photoview/photos/`).
- `caddy/`: the shared front end (automatic HTTPS, compression, `noindex`, 2 MB request bodies, the "Live demo hosted by Simafri"
  badge). `photoview/site.caddy` is the demo's own site block.

## Nightly reset

`systemd/demos-reset@.timer` runs `reset-demo.sh photoview` every night at 03:00 UTC (up to 20 minutes later).
The script pulls the latest images, removes the containers and their volumes, starts the demo on its private
network, seeds it, checks that the `demo` user sees the albums, and only then connects it to the network Caddy
serves. A failed reset is tried again two minutes later. Anything a visitor changes is gone the next morning, and the
demo follows `master` from one night to the next. Application logs are kept for 14 days, to read the cause of a failure.

The reset also ends every session. `photoview/site.caddy` clears the old session cookie of a returning visitor, who
lands on the login page instead of an "invalid authorization token" error.

## Secrets

The admin password lives in `photoview/secrets.env` on the server, outside this repository.
`photoview/secrets.env.example` shows its shape.

## Contact

Questions, or a request to change or take the demo down: please open an issue here.
