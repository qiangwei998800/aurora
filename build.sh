#!/bin/sh
# build.sh — 一条命令编译 Aurora（Mac / Linux 通用）
# 用法: sh build.sh
set -e

if [ -z "$THEOS" ]; then
  if [ -d "$HOME/theos" ]; then
    export THEOS="$HOME/theos"
  else
    echo "[1/3] 没找到 theos，开始装..."
    git clone --recursive https://github.com/theos/theos.git "$HOME/theos"
    export THEOS="$HOME/theos"
  fi
fi

if [ ! -d "$THEOS/sdks" ] || [ -z "$(ls -A "$THEOS/sdks" 2>/dev/null)" ]; then
  echo "[2/3] 下载 iOS SDK..."
  curl -sL https://github.com/theos/sdks/archive/master.zip -o /tmp/sdks.zip
  unzip -q -o /tmp/sdks.zip -d "$HOME"
  rm -rf "$THEOS/sdks"
  mv "$HOME/sdks-master" "$THEOS/sdks"
fi

echo "[3/3] 编译..."
export PATH="$THEOS/bin:$PATH"
make clean package FINALPACKAGE=1

echo ""
echo "产物:"
ls -la packages/*.deb

mkdir -p out
dpkg-deb -x packages/*.deb out 2>/dev/null || true
DYLIB=$(find out -name "*.dylib" | head -1)
if [ -n "$DYLIB" ]; then
  cp "$DYLIB" .
  echo ""
  echo "dylib: $(basename "$DYLIB")"
  echo "拿去全能签注入就行。"
else
  echo ""
  echo "没找到 dylib（可能 deb 结构不同），直接装 packages/*.deb"
fi
