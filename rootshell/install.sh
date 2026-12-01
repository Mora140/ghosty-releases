# Ghostly installer for rootshell (App Store). In a rootshell tab:
#   sh -c "$(curl -fsSL <this file's address>)"
# Puts Ghostly's installer in ~/bin/ghostly.wasm, the ghostly command in
# ~/.rootshellrc, and runs it. Run it again to update.
#
# rootshell's sh runs a script given with -c, not one piped to it, and its
# interpreter runs no pipeline of programs: so this script has no pipes, no
# loops, no && and no !. rootshell has no sha256sum, so ghostly.wasm checks its own
# download against SHA256 (`verify`).
# Shape from siboot's rootshell/install.sh (FrizzleM/siboot, MIT, used with
# the author's permission).
SHA256=2279d68d18cb78988170fd85561fc170ad9a24adbdf7797b621360b28c4a8649
cd ~ || exit 1
# rootshell holds this tab's curl and mkdir while Ghostly runs in another
# tab: then only its page opens.
if [ -f .ghostly/live ]; then
  if [ -f bin/ghostly.wasm ]; then
    if bin/ghostly.wasm --join install; then exit 0; fi
  fi
fi
[ -d bin ] || mkdir bin
[ -d .ghostly ] || mkdir .ghostly
echo "Downloading Ghostly..."
# No `!`: rootshell's sh may not negate. A failed download or check leaves
# the installed bin/ghostly.wasm as it was.
if curl -fsL --connect-timeout 20 -o bin/ghostly-new.wasm "https://raw.githubusercontent.com/Mora140/ghosty-releases/phone-next/rootshell/ghostly-2279d68d18cb.wasm"; then :; else
  rm -f bin/ghostly-new.wasm
  echo "Ghostly could not be downloaded, so try again."
  exit 1
fi
if bin/ghostly-new.wasm verify bin/ghostly-new.wasm "$SHA256"; then :; else
  rm -f bin/ghostly-new.wasm
  echo "The download arrived damaged, so try again."
  exit 1
fi
mv -f bin/ghostly-new.wasm bin/ghostly.wasm || exit 1
bin/ghostly.wasm install || exit 1
ifconfig en0 > .ghostly/ifconfig.txt
bin/ghostly.wasm
