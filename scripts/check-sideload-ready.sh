#!/bin/sh
# Проверяет, что проект можно переподписать бесплатным Apple ID:
# нет платных entitlements и неподписанная сборка описана в GitHub Actions.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
fail=0

if find "$ROOT/ios" -name '*.entitlements' | grep -q .; then
  echo "Найден файл .entitlements. Для iloader он не нужен и может помешать бесплатной подписи."
  fail=1
fi

if grep -R -n -E 'aps-environment|com\.apple\.developer\.icloud|com\.apple\.security\.application-groups|associated-domains|remote-notification' \
  "$ROOT/ios" \
  --include='*.plist' --include='*.entitlements' --include='*.pbxproj' --include='*.swift' --include='*.xcconfig'
then
  echo "В проекте есть возможность, для которой нужен платный аккаунт Apple."
  fail=1
fi

if ! grep -q '<key>ITSAppUsesNonExemptEncryption</key>' "$ROOT/ios/Moon/Info.plist"; then
  echo "В Info.plist нет ITSAppUsesNonExemptEncryption."
  fail=1
fi

if ! grep -q '<key>NSLocationWhenInUseUsageDescription</key>' "$ROOT/ios/Moon/Info.plist"; then
  echo "В Info.plist нет NSLocationWhenInUseUsageDescription: без него запрос геолокации уронит приложение."
  fail=1
fi

# iloader и Apple берут имя App ID из Info.plist и отвергают кириллицу.
# Русское имя под иконкой задаётся в ru.lproj/InfoPlist.strings.
if grep -A1 -E '<key>CFBundle(Display)?Name</key>' "$ROOT/ios/Moon/Info.plist" \
  | grep -v '<key>' | LC_ALL=C grep -q '[^ -~[:space:]]'
then
  echo "В Info.plist имя приложения не латиницей. Для бесплатной подписи нужна латиница."
  fail=1
fi

for needle in 'CODE_SIGNING_ALLOWED=NO' 'upload-artifact' 'action-gh-release'; do
  if ! grep -q "$needle" "$ROOT/.github/workflows/ios-unsigned.yml"; then
    echo "В ios-unsigned.yml нет $needle."
    fail=1
  fi
done

if ! grep -q 'Payload' "$ROOT/scripts/package-unsigned-ipa.sh"; then
  echo "Скрипт упаковки IPA не кладёт приложение в Payload/."
  fail=1
fi

for file in "$ROOT"/ios/Moon/*.swift "$ROOT"/ios/Moon/Astronomy/*.swift "$ROOT"/ios/MoonTests/*.swift; do
  base=$(basename "$file")
  if ! grep -q "$base" "$ROOT/ios/Moon.xcodeproj/project.pbxproj"; then
    echo "Файл $base не входит в Xcode-проект."
    fail=1
  fi
done

scheme="$ROOT/ios/Moon.xcodeproj/xcshareddata/xcschemes/Moon.xcscheme"
if [ ! -f "$scheme" ]; then
  echo "Нет общей схемы Moon."
  fail=1
else
  ids=$(sed -n 's/.*BlueprintIdentifier = "\([A-F0-9]*\)".*/\1/p' "$scheme")
  for id in $ids; do
    if ! grep -q "$id" "$ROOT/ios/Moon.xcodeproj/project.pbxproj"; then
      echo "Схема ссылается на неизвестный target $id"
      fail=1
    fi
  done
fi

if [ "$fail" -ne 0 ]; then
  exit 1
fi

echo "Проект готов к переподписи бесплатным Apple ID."
