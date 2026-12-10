#!/usr/bin/env bash
# Smoke test: builds the image and checks the standalone mode (no ZK_HOST) and the SolrCloud mode (with ZooKeeper).
set -uo pipefail
cd "$(dirname "$0")"
IMAGE=${SOLR_TEST_IMAGE:-gvsolr-test}
export SOLR_TEST_IMAGE=$IMAGE
FAILED=0

docker build -q -t "$IMAGE" .. >/dev/null || { echo "FAIL: image build"; exit 1; }

wait_for() { # url, pattern, seconds
    local end=$((SECONDS + $3))
    while (( SECONDS < end )); do
        curl -sf "$1" 2>/dev/null | grep -q "$2" && return 0
        sleep 2
    done
    return 1
}

check() { # description, command...
    local desc=$1; shift
    if "$@"; then echo "PASS: $desc"; else echo "FAIL: $desc"; FAILED=1; fi
}

health() { # project
    local id end=$((SECONDS + 120))
    id=$(docker compose -p "$1" ps -q solr)
    while (( SECONDS < end )); do
        [ "$(docker inspect -f '{{.State.Health.Status}}' "$id")" = healthy ] && return 0
        sleep 3
    done
    return 1
}

# Standalone
P=gvsolr-standalone-$$
trap 'docker compose -p gvsolr-standalone-$$ down -v >/dev/null 2>&1; docker compose -p gvsolr-cloud-$$ --profile cloud down -v >/dev/null 2>&1' EXIT
ZK_HOST= docker compose -p "$P" up -d solr >/dev/null 2>&1
PORT=$(docker compose -p "$P" port solr 8983 | cut -d: -f2)
URL=http://127.0.0.1:$PORT/solr
check "standalone: core current answers ping" wait_for "$URL/current/admin/ping" '"status":"OK"' 120
check "standalone: container becomes healthy" health "$P"
curl -sf -H 'Content-Type: application/json' "$URL/current/update?commit=true" \
    -d '[{"PI":"smoke","DOCTYPE":"DOCSTRCT","IDDOC":"1"}]' >/dev/null
check "standalone: indexed document is found" wait_for "$URL/current/select?q=PI:smoke" '"numFound":1' 10
docker compose -p "$P" down -v >/dev/null 2>&1

# SolrCloud
P=gvsolr-cloud-$$
ZK_HOST=zookeeper:2181 docker compose -p "$P" --profile cloud up -d >/dev/null 2>&1
PORT=$(docker compose -p "$P" port solr 8983 | cut -d: -f2)
URL=http://127.0.0.1:$PORT/solr
check "cloud: collection1 exists" wait_for "$URL/admin/collections?action=LIST" 'collection1' 180
check "cloud: alias current exists" wait_for "$URL/admin/collections?action=LISTALIASES" '"current"' 60

exit $FAILED
