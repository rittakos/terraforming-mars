#!/usr/bin/env bash
set -euo pipefail
image="$1"
name="mars-release-smoke"
docker create --name "$name" --network none --init --read-only --user tfm --cap-drop ALL \
  --security-opt no-new-privileges:true --mount type=volume,dst=/usr/src/app/db \
  --memory 512m --pids-limit 128 -e SERVER_ID=synthetic-ci-only "$image" >/dev/null
trap 'rc=$?; if [ "$rc" -ne 0 ]; then docker logs "$name" >&2 || true; fi; docker rm -f -v "$name" >/dev/null; exit "$rc"' EXIT
ready() {
  for i in $(seq 1 60); do
    if docker exec "$name" node -e 'const r=require("http").get("http://127.0.0.1:8080/",x=>{x.resume();process.exit(x.statusCode===200?0:1)});r.on("error",()=>process.exit(1));r.setTimeout(3000,()=>r.destroy())'; then return; fi
    [ "$(docker inspect -f '{{.State.Running}}' "$name")" = true ] || return 1
    sleep 2
  done
  return 1
}
docker start "$name"
ready
docker exec "$name" node -e 'const d=new(require("sqlite3").Database)("/usr/src/app/db/game.db");d.serialize(()=>{d.run("CREATE TABLE release_fixture (v TEXT)",e=>{if(e)process.exit(1)});d.run("INSERT INTO release_fixture VALUES (\x27ok\x27)",e=>{if(e)process.exit(1);d.close(e=>process.exit(e?1:0))})})'
docker stop --time 20 "$name"
case "$(docker inspect -f '{{.State.ExitCode}}:{{.State.OOMKilled}}' "$name")" in 0:false|143:false) ;; *) exit 1 ;; esac
docker start "$name"
ready
docker exec "$name" node -e 'const d=new(require("sqlite3").Database)("/usr/src/app/db/game.db",require("sqlite3").OPEN_READONLY);d.get("PRAGMA integrity_check",(e,r)=>{if(e||!r||r.integrity_check!=="ok")process.exit(1);d.get("SELECT v FROM release_fixture",(e,r)=>{if(e||!r||r.v!=="ok")process.exit(1);d.get("SELECT count(*) n FROM sqlite_master WHERE type=\x27table\x27 AND name IN (\x27games\x27,\x27participants\x27,\x27game_results\x27,\x27completed_game\x27,\x27session\x27)",(e,r)=>d.close(()=>process.exit(e||!r||r.n!==5?1:0)))})})'
