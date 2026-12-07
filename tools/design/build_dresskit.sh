#!/usr/bin/env bash
# Rebuild src/shared/Config/DressKit.luau from every assets/design/VaultDress/vault-dress-<element>.js (Vault Cell gun
# dressing; anatomy is data the element files import). Run from the repo root after pulling the kits from Claude Design.
set -e
cd "$(dirname "$0")/../.."
kits=$(ls assets/design/VaultDress/vault-dress-*.js | grep -v anatomy)
{
	printf -- '-- Vault Cell element dressing kits (Claude Design, assets/design/VaultDress/vault-dress-<element>.js).\n'
	printf -- '-- Generated: tools/design/build_dresskit.sh. Assets key <Element>Dress_<Gun>; read by FX/ElementLook.\n'
	printf -- '-- Do not hand-edit: regenerate from the kits.\n'
	KIT_PREC=4 node tools/design/kit_to_parts.mjs $kits
} > src/shared/Config/DressKit.luau.tmp
mv src/shared/Config/DressKit.luau.tmp src/shared/Config/DressKit.luau
grep -oE '^	[A-Za-z]+Dress_[A-Za-z0-9]+' src/shared/Config/DressKit.luau | tr -d '\t' | tr '\n' ' '; echo
