#!/usr/bin/env bash
# 官网与后端共用部署密钥解析和主机公钥准备流程。
set -euo pipefail
umask 077
: "${SERVER_SSH_KEY:?缺少 SERVER_SSH_KEY}" "${SERVER_HOST:?缺少 SERVER_HOST}"
ssh_dir=${1:?缺少 SSH 目录}
mkdir -p "$ssh_dir"
key_file="$ssh_dir/id_deploy"

# Secret 里常见的粘贴事故，都会让 OpenSSH 报 “Load key ...: error in libcrypto”：
#   1) 换行被存成字面量 \n / \r；2) CRLF 行尾；3) 整段被 base64 包了一层；
#   4) BEGIN 行和 base64 正文粘在一起（少了一个换行，PEM 解析器只认独占一行的头）。
# 前三种先归一化；最后一种直接按“取正文 → 去空白 → 重新折行”重建，与原始格式无关。
key=${SERVER_SSH_KEY//\\r/}
key=${key//\\n/$'\n'}
key=${key//$'\r'/}
if [[ "$key" != *"PRIVATE KEY"* ]]; then
  if decoded=$(printf '%s' "$key" | base64 -d 2>/dev/null) \
    && [[ "$decoded" == *"PRIVATE KEY"* ]]; then
    key=$decoded
    echo "Secret 是 base64 包装的，已自动解码。"
  fi
fi
if [[ "$key" =~ -----BEGIN[[:space:]]([[:alpha:][:digit:] ]+)-----(.*)-----END[[:space:]]([[:alpha:][:digit:] ]+)----- ]]; then
  kind=${BASH_REMATCH[1]}
  # base64 正文里不会有空白，整体去掉后按 64 列重新折行即可。
  body=${BASH_REMATCH[2]//[[:space:]]/}
  body=$(printf '%s' "$body" | fold -w 64)
  printf '%s\n' "-----BEGIN $kind-----" "$body" "-----END $kind-----" \
    > "$key_file"
else
  echo "Secret 里找不到完整的「-----BEGIN …-----」到「-----END …-----」。" >&2
  echo "看起来贴成了公钥、只贴了一行，或内容被截断。" >&2
  exit 1
fi
chmod 600 "$key_file"

if ! ssh-keygen -y -P '' -f "$key_file" > /dev/null; then
  echo "私钥无法解析：内容被截断、格式不对，或是带口令的加密私钥（CI 里没法输入口令）。" >&2
  echo "请在服务器上重新生成密钥（不要加口令），把私钥完整内容贴进 Secret。" >&2
  exit 1
fi

if [[ -n "${SERVER_KNOWN_HOSTS:-}" ]]; then
  # 已经配置固定主机公钥时，继续使用该记录。
  printf '%s\n' "$SERVER_KNOWN_HOSTS" > "$ssh_dir/known_hosts"
else
  ssh-keyscan -H -p "${SERVER_PORT:-22}" -- "$SERVER_HOST" > "$ssh_dir/known_hosts"
fi
test -s "$ssh_dir/known_hosts"
