#!/bin/bash
set -eu
test "$(uname -sm)" = "Darwin arm64"
mkdir -p .local
cd .local
fetch_scanner(){
 curl --fail --location --proto '=https' --max-time 180 "https://github.com/$1" -o "$2.download"
 echo "$3  $2.download" | shasum -a 256 -c -
 if [[ $1 == *.gz ]];then tar -xzf "$2.download" "$2";else cp "$2.download" "$2"; fi
 chmod 700 "$2"
}
fetch_scanner gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_darwin_arm64.tar.gz gitleaks b40ab0ae55c505963e365f271a8d3846efbc170aa17f2607f13df610a9aeb6a5
fetch_scanner rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_darwin_arm64.tar.gz actionlint aba9ced2dee8d27fecca3dc7feb1a7f9a52caefa1eb46f3271ea66b6e0e6953f
fetch_scanner google/osv-scanner/releases/download/v2.8.0/osv-scanner_darwin_arm64 osv-scanner 43dae2cfd45e3ccddeef50218a098a89b35e6f72aad500b94095cea58fad3ee8
