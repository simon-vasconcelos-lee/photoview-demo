#!/bin/sh
# Photoview: admin with a random password, "demo" user on /photos, then a scan of the photos.
set -e
U=http://app/api/graphql
gql() { curl -sS -m 30 -H "Content-Type: application/json" ${T:+-H "Authorization: Bearer $T" --cookie "auth-token=$T"} --data "$1" "$U"; }
i=0; until curl -s -o /dev/null -m 5 "$U"; do i=$((i+1)); [ $i -lt 60 ] || { echo "photoview: no answer"; exit 1; }; sleep 2; done
P=$PHOTOVIEW_ADMIN_PASSWORD
r=$(gql "{\"query\":\"mutation(\$p:String!){initialSetupWizard(username:\\\"admin\\\",password:\$p,rootPath:\\\"/photos\\\"){success status token}}\",\"variables\":{\"p\":\"$P\"}}")
T=$(echo "$r" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$T" ] || { echo "photoview: no admin token: $r"; exit 1; }
r=$(gql '{"query":"mutation{createUser(username:\"demo\",password:\"demo1234\",admin:false){id}}"}')
ID=$(echo "$r" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p')
[ -n "$ID" ] || { echo "photoview: demo user not created: $r"; exit 1; }
gql "{\"query\":\"mutation{userAddRootPath(id:\\\"$ID\\\",rootPath:\\\"/photos\\\"){id title}}\"}"; echo
gql '{"query":"mutation{scanAll{success message}}"}'; echo
# An empty gallery would still answer 200 all day: log in as a visitor, and wait for the albums.
T=; r=$(gql '{"query":"mutation{authorizeUser(username:\"demo\",password:\"demo1234\"){success token}}"}')
T=$(echo "$r" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$T" ] || { echo "photoview: demo cannot log in: $r"; exit 1; }
i=0; until gql '{"query":"{myAlbums{id}}"}' | grep -q '"id"'; do i=$((i+1)); [ $i -lt 60 ] || { echo "photoview: no album after the scan"; exit 1; }; sleep 2; done
