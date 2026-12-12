#!/usr/bin/env bash
# 与 VS Code 的开发启动项共用配置，其他参数原样交给 Flutter。
set -euo pipefail
cd "$(dirname "$0")/.."
exec flutter run --dart-define-from-file=config/dev.json "$@"
