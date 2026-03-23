#!/bin/bash
# Patch sendMsg timeout after NapCat fully starts
# Runs in background, polls until napcat.mjs exists and is ready

(
    for i in $(seq 1 120); do
        if [ -f /app/napcat/napcat.mjs ] && grep -q 'totalSize / 1024 / 256' /app/napcat/napcat.mjs 2>/dev/null; then
            sed -i 's|1e4 + totalSize / 1024 / 256|3e4 + totalSize / 1024 / 128|' /app/napcat/napcat.mjs
            echo "[Patch] sendMsg timeout increased (30s base + 128KB/s)"
            break
        fi
        sleep 1
    done
) &

exec bash /app/entrypoint.sh
