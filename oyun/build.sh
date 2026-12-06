#!/bin/sh
# oyun/src/main.js → oyun/game.js (three.js dahil tek dosya)
# Kullanım: NODE_MODULES_DIR=/yol/node_modules sh oyun/build.sh   (içinde three ve esbuild kurulu olmalı)
set -e
cd "$(dirname "$0")"
NODE_PATH="${NODE_MODULES_DIR:?NODE_MODULES_DIR gerekli}" "$NODE_MODULES_DIR/.bin/esbuild" src/main.js --bundle --minify --format=iife --target=es2019 --outfile=game.js
