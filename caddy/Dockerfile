# Caddy with replace-response: adds the "Live demo hosted by Simafri" badge to the demos' HTML pages.
FROM caddy:2-builder AS construction
RUN xcaddy build --with github.com/caddyserver/replace-response
FROM caddy:2
COPY --from=construction /usr/bin/caddy /usr/bin/caddy
