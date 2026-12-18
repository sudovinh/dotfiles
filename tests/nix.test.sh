# Finding nix (scripts/find-nix.sh) and installing nix-darwin (make/nix-darwin.mk).

# A nix that builds, and evaluates the Brewfile to one cask.
nix_ok() { stub nix 'case "$*" in *" eval "*) echo "cask \"foo\"" ;; esac'; }

test_find_nix_prefers_nix_on_path() {
	stub nix
	stub_at "$SANDBOX/nix-profile/bin" nix
	run mk_var NIX_BIN
	assert_eq "$STUBS/nix" "$out"
}

test_find_nix_falls_back_to_known_locations() {
	stub_at "$SANDBOX/nix-profile/bin" nix
	run mk_var NIX_BIN
	assert_eq "$SANDBOX/nix-profile/bin/nix" "$out"
}

test_find_nix_takes_newest_nix_in_store() {
	# Hash order (zzz, mmm, aaa) differs from version order.
	stub_at "$NIX_STORE/zzz-nix-2.18.1/bin" nix
	stub_at "$NIX_STORE/mmm-nix-2.9.0/bin" nix
	stub_at "$NIX_STORE/aaa-nix-2.24.3/bin" nix
	mkdir -p "$NIX_STORE/bbb-nix-2.30.0-man/share"
	run mk_var NIX_BIN
	assert_eq "$NIX_STORE/aaa-nix-2.24.3/bin/nix" "$out"
}

test_find_nix_prints_nothing_without_nix() {
	run mk_var NIX_BIN
	assert_eq "" "$out"
}

test_install_nix_darwin_stops_without_nix() {
	run mk install-nix-darwin
	assert_failed
	assert_out "nix not found"
	assert_not_called "sudo"
}

test_soft_install_lets_setup_continue_without_nix() {
	run mk _install-nix-darwin-soft
	assert_ok
	assert_out "Warning: nix-darwin switch failed"
}

test_install_nix_darwin_first_run() {
	nix_ok
	mkdir -p "$BREW_TAPS_DIR"
	run mk install-nix-darwin
	assert_ok
	assert_called "nix --extra-experimental-features nix-command flakes build --impure --no-link $REPO#darwinConfigurations.work.system"
	assert_called "eval --impure --raw $REPO#darwinConfigurations.work.config.homebrew.brewfile"
	# nix-homebrew needs the old Taps dir out of the way.
	assert_called "sudo mv -n $BREW_TAPS_DIR $BREW_TAPS_DIR.before-nix-homebrew"
	assert_called "sudo -H env NIX_SSL_CERT_FILE=/etc/ssl/cert.pem $STUBS/nix"
	assert_called "run --inputs-from $REPO nix-darwin#darwin-rebuild -- switch --impure --flake $REPO#work"
	assert_before " build " "sudo"
}

test_install_nix_darwin_reuses_darwin_rebuild() {
	nix_ok
	stub_at "$SANDBOX/system/bin" darwin-rebuild
	mkdir -p "$BREW_TAPS_DIR"
	run mk install-nix-darwin
	assert_ok
	assert_called "sudo -H env NIX_SSL_CERT_FILE=/etc/ssl/cert.pem $SANDBOX/system/bin/darwin-rebuild switch --impure --flake $REPO#work"
	assert_not_called "sudo mv"
	assert_not_called "nix-darwin#darwin-rebuild"
}

test_install_nix_darwin_uses_profile_and_ca_bundle() {
	write_env main "NIX_CA_BUNDLE=/corp/ca.pem"
	nix_ok
	stub_at "$SANDBOX/system/bin" darwin-rebuild
	run mk install-nix-darwin
	assert_ok
	assert_called "darwinConfigurations.main.system"
	assert_called "NIX_SSL_CERT_FILE=/corp/ca.pem"
	assert_called "--flake $REPO#main"
}

test_install_nix_darwin_build_failure_changes_nothing() {
	stub nix 'case "$*" in *" build "*) exit 1 ;; esac'
	run mk install-nix-darwin
	assert_failed
	assert_not_called "sudo"
}

test_install_nix_darwin_stops_when_preflight_fails() {
	nix_ok
	mkdir -p "$XCODE_APP/Contents"
	stub defaults 'echo 15.4'
	stub sw_vers 'echo 26.1'
	run mk install-nix-darwin
	assert_failed
	assert_out "Xcode 15 is too old for macOS 26"
	assert_not_called "sudo"
}

test_install_nix_darwin_skips_on_linux() {
	FAKE_OS=Linux
	run mk install-nix-darwin
	assert_ok
	assert_out "Skipping nix-darwin"
	assert_not_called "nix"
}
