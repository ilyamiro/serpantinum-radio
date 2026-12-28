#!/usr/bin/env bash
for program in ffmpeg pw-play setpriv; do
    command -v "$program" >/dev/null || { echo "missing $program" >&2; exit 127; }
done

raw=()
pw-play --help | grep -q -- --raw && raw=(--raw)

exec setpriv --pdeathsig KILL pw-play "${raw[@]}" --format s16 --rate 48000 --channels 2 -P "$2" - < <(
    exec setpriv --pdeathsig KILL ffmpeg -nostdin -hide_banner -nostats -loglevel verbose \
        -protocol_whitelist http,https,tls,tcp,crypto -rw_timeout 10000000 \
        -i "$1" -vn -f s16le -ac 2 -ar 48000 -
)
