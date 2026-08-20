#!/bin/bash
# Cross-build einkbridge against the reMarkable SDK.
# Requires: rustup target add aarch64-unknown-linux-gnu; the ferrari SDK installed.
# Set RM_SDK to the SDK root (dir with environment-setup-*), and QUILL_LIB to
# the dir holding libquill.so (built from github.com/MaximeRivest/quill).
set -euo pipefail
cd "$(dirname "$0")"
: "${RM_SDK:?set RM_SDK to your reMarkable SDK root}"
ENV=$(ls "$RM_SDK"/environment-setup-* | head -n1)
unset LD_LIBRARY_PATH
# shellcheck disable=SC1090
source "$ENV"
cat > /tmp/einkbridge-sdk-cc.sh <<EOT
#!/bin/bash
exec $CC "\$@"
EOT
chmod +x /tmp/einkbridge-sdk-cc.sh
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=/tmp/einkbridge-sdk-cc.sh
cargo build --release --target aarch64-unknown-linux-gnu "$@"
echo "built: target/aarch64-unknown-linux-gnu/release/einkbridge"
