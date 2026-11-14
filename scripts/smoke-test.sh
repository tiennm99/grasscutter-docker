#!/bin/sh
# Start one built image against a throwaway MongoDB and check that it serves:
# the server reaches "Done!", dispatch answers /query_region_list with 200,
# and `gc-cmd account create` writes an account to MongoDB. Removes every
# container and the network it created, whatever the result.
#
# Usage: scripts/smoke-test.sh <image:tag>   (for example grasscutter:7.0)
set -eu

image=${1:?usage: scripts/smoke-test.sh <image:tag>}
id=gc-smoke-$$
net=$id
db=$id-mongodb
gc=$id-server
user=smoke$$

fail() {
	echo "smoke: FAIL: $*" >&2
	docker logs --tail 40 "$gc" >&2 2>&1 || true
	exit 1
}

cleanup() {
	docker rm -f -v "$gc" "$db" >/dev/null 2>&1 || true
	docker network rm "$net" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

docker network create "$net" >/dev/null
docker run -d --name "$db" --network "$net" mongo:8 >/dev/null
docker run -d --name "$gc" --network "$net" \
	-e GC_DB_URI="mongodb://$db:27017" -e GC_DB_NAME=grasscutter \
	-e GC_ACCESS_ADDRESS=127.0.0.1 "$image" >/dev/null

echo "smoke: waiting for $image to start"
i=0
until docker logs "$gc" 2>&1 | grep -q 'Done!'; do
	[ "$(docker inspect -f '{{.State.Running}}' "$gc")" = true ] || fail "server exited"
	i=$((i + 1))
	[ "$i" -le 300 ] || fail "no \"Done!\" after 300 s"
	sleep 1
done
echo "smoke: started after about $i s"

code=000
for scheme in https http; do
	code=$(docker run --rm --network "$net" curlimages/curl:latest \
		-sk -o /dev/null -w '%{http_code}' "$scheme://$gc:443/query_region_list" || true)
	[ "$code" = 200 ] && break
done
[ "$code" = 200 ] || fail "dispatch answered $code"
echo "smoke: dispatch 200 over $scheme"

docker exec "$gc" gc-cmd account create "$user" >/dev/null
i=0
until [ "$(docker exec "$db" mongosh --quiet --eval \
	"db.getSiblingDB('grasscutter').accounts.countDocuments({username: '$user'})")" = 1 ]; do
	i=$((i + 1))
	[ "$i" -le 30 ] || fail "account $user not in MongoDB after 30 s"
	sleep 1
done
echo "smoke: account created"

echo "smoke: PASS $image"
