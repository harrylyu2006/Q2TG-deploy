FROM ghcr.io/clansty/q2tg:sleepyfox

# Bug fixes based on https://github.com/clansty/Q2TG/pull/256
# and inlineDigitInput missing length variable fix
RUN set -e \
    # 1. NapCat friend list: uin -> uin || user_id
    && sed -i '0,/uid: parseInt(it.uin)/s/parseInt(it.uin)/parseInt(it.uin || it.user_id)/' /app/build/index.js \
    # 2. NapCat friend list: nick -> nick || nickname, uin -> uin || user_id
    && sed -i '0,/nickname: friend.nick,/s/nickname: friend.nick,/nickname: friend.nick || friend.nickname,/' /app/build/index.js \
    && sed -i '0,/uid: parseInt(friend.uin)/s/parseInt(friend.uin)/parseInt(friend.uin || friend.user_id)/' /app/build/index.js \
    # 3. generateRichHeaderUrl: guard for empty WEB_ENDPOINT
    && sed -i 's/generateRichHeaderUrl(apiKey, userId, messageHeader = "") {/generateRichHeaderUrl(apiKey, userId, messageHeader = "") {\n    if (!env_default.WEB_ENDPOINT) return "";/' /app/build/index.js \
    # 4. onSelectChatPersonal: try-catch for avatar loading
    && sed -i 's/const avatar = await getAvatar(roomId);/let avatar; try { avatar = await getAvatar(roomId); } catch (e) { avatar = null; }/' /app/build/index.js \
    && sed -i 's/file: new import_uploads.CustomFile("avatar.png", avatar.length, "", avatar)/file: avatar ? new import_uploads.CustomFile("avatar.png", avatar.length, "", avatar) : undefined/' /app/build/index.js \
    # 5. fetchFile: guard for empty URL
    && sed -i '0,/async function fetchFile(url2) {/s/async function fetchFile(url2) {/async function fetchFile(url2) {\n  if (!url2) return Buffer.alloc(0);/' /app/build/index.js \
    # 6. inlineDigitInput: add missing length variable
    && sed -i '0,/async function inlineDigitInput(chat) {/s/async function inlineDigitInput(chat) {/async function inlineDigitInput(chat) {\n    const length = 15;/' /app/build/index.js
