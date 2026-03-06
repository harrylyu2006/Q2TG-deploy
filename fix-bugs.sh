#!/bin/bash
# Q2TG Bug Fixes
# Based on: https://github.com/clansty/Q2TG/pull/256
#
# Fixes applied to the compiled /app/build/index.js inside the q2tg container:
#   1. NapCat friend list: use user_id/nickname as fallback for uin/nick
#   2. Avatar crash: try-catch in onSelectChatPersonal
#   3. Empty URL crash: guard in fetchFile
#   4. WEB_ENDPOINT crash: guard in generateRichHeaderUrl
#   5. inlineDigitInput: add missing length variable

set -e

CONTAINER="${1:-q2tg-q2tg-1}"

echo "Applying bug fixes to $CONTAINER..."

# Backup
docker exec "$CONTAINER" cp /app/build/index.js /app/build/index.js.bak

# --- Fix 1: NapCat friend list compatibility ---
# Find the line with "uid: parseInt(it.uin)" in the first friend parsing block
LINE=$(docker exec "$CONTAINER" grep -n 'uid: parseInt(it.uin)' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$LINE" ]; then
  docker exec "$CONTAINER" sed -i "${LINE}s/parseInt(it.uin)/parseInt(it.uin || it.user_id)/" /app/build/index.js
  echo "  [1/6] Fixed first friend list uin parsing (line $LINE)"
fi

# Find the second block with friend.nick and friend.uin
NICK_LINE=$(docker exec "$CONTAINER" grep -n 'nickname: friend.nick,' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$NICK_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${NICK_LINE}s/nickname: friend.nick,/nickname: friend.nick || friend.nickname,/" /app/build/index.js
  echo "  [2/6] Fixed friend nickname fallback (line $NICK_LINE)"
fi

UIN_LINE=$(docker exec "$CONTAINER" grep -n 'uid: parseInt(friend.uin)' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$UIN_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${UIN_LINE}s/parseInt(friend.uin)/parseInt(friend.uin || friend.user_id)/" /app/build/index.js
  echo "  [3/6] Fixed friend uid fallback (line $UIN_LINE)"
fi

# --- Fix 2: generateRichHeaderUrl WEB_ENDPOINT guard ---
RICH_LINE=$(docker exec "$CONTAINER" grep -n 'generateRichHeaderUrl(apiKey, userId, messageHeader = "") {' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$RICH_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${RICH_LINE}s/generateRichHeaderUrl(apiKey, userId, messageHeader = \"\") {/generateRichHeaderUrl(apiKey, userId, messageHeader = \"\") {\n    if (!env_default.WEB_ENDPOINT) return \"\";/" /app/build/index.js
  echo "  [4/6] Added WEB_ENDPOINT guard to generateRichHeaderUrl"
fi

# --- Fix 3: onSelectChatPersonal avatar crash ---
AVATAR_LINE=$(docker exec "$CONTAINER" grep -n 'const avatar = await getAvatar(roomId);' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$AVATAR_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${AVATAR_LINE}s/const avatar = await getAvatar(roomId);/let avatar; try { avatar = await getAvatar(roomId); } catch (e) { avatar = null; }/" /app/build/index.js
  docker exec "$CONTAINER" sed -i 's/file: new import_uploads.CustomFile("avatar.png", avatar.length, "", avatar)/file: avatar ? new import_uploads.CustomFile("avatar.png", avatar.length, "", avatar) : undefined/' /app/build/index.js
  echo "  [5/6] Fixed avatar crash in onSelectChatPersonal"
fi

# --- Fix 4: fetchFile empty URL guard ---
FETCH_LINE=$(docker exec "$CONTAINER" grep -n 'async function fetchFile(url2) {' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$FETCH_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${FETCH_LINE}s/async function fetchFile(url2) {/async function fetchFile(url2) {\n  if (!url2) return Buffer.alloc(0);/" /app/build/index.js
  echo "  [6/6] Added empty URL guard to fetchFile"
fi

# --- Fix 5: inlineDigitInput missing length variable ---
INLINE_LINE=$(docker exec "$CONTAINER" grep -n 'async function inlineDigitInput(chat) {' /app/build/index.js | head -1 | cut -d: -f1)
if [ -n "$INLINE_LINE" ]; then
  docker exec "$CONTAINER" sed -i "${INLINE_LINE}s/async function inlineDigitInput(chat) {/async function inlineDigitInput(chat) {\n    const length = 15;/" /app/build/index.js
  echo "  [bonus] Fixed inlineDigitInput missing length variable"
fi

echo ""
echo "All fixes applied. Restart the container to take effect:"
echo "  docker compose restart q2tg"
