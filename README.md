# pocket-ic-harness

[![license-mit](https://img.shields.io/crates/l/pocket-ic-harness.svg?logo=rust)](https://opensource.org/licenses/MIT)
[![repo-stars](https://img.shields.io/github/stars/veeso/pocket-ic-harness?style=flat)](https://github.com/veeso/pocket-ic-harness/stargazers)
[![downloads](https://img.shields.io/crates/d/pocket-ic-harness.svg?logo=rust)](https://crates.io/crates/pocket-ic-harness)
[![latest-version](https://img.shields.io/crates/v/pocket-ic-harness.svg?logo=rust)](https://crates.io/crates/pocket-ic-harness)
[![conventional-commits](https://img.shields.io/badge/Conventional%20Commits-1.0.0-%23FE5196?logo=conventionalcommits&logoColor=white)](https://conventionalcommits.org)

[![ci](https://github.com/veeso/pocket-ic-harness/actions/workflows/ci.yml/badge.svg)](https://github.com/veeso/pocket-ic-harness/actions)
[![docs](https://docs.rs/pocket-ic-harness/badge.svg?logo=rust)](https://docs.rs/pocket-ic-harness)

A test harness for Internet Computer canisters using PocketIC.

## Overview

pocket-ic-harness provides reusable utilities for integration testing IC canisters
with PocketIC:

- **`Canister` trait** - define your canisters, their WASM paths, and their init arguments
- **`PocketIcTestEnv<C>`** - generic test environment that creates and installs every canister
- **`PocketIcClient`** - typed query/update calls with Candid encoding
- **`init_new_agent()`** - create IC agents against PocketIC endpoints
- **`#[pocket_ic_harness::test]`** - proc-macro for automatic setup/teardown

## Quick Start

### Requirements

Install the tools needed to build and test your canisters:

- A Rust toolchain, installed with [rustup](https://rustup.rs).
- The `wasm32-unknown-unknown` target, to compile canisters to WASM:

  ```bash
  rustup target add wasm32-unknown-unknown
  ```

- [ic-wasm](https://github.com/dfinity/ic-wasm), to shrink and optimize the
  canister WASM. Install it with the shell script:

  ```bash
  curl --proto '=https' --tlsv1.2 -LsSf https://github.com/dfinity/ic-wasm/releases/latest/download/ic-wasm-installer.sh | sh
  ```

  Or with npm or Homebrew:

  ```bash
  npm install -g @icp-sdk/ic-wasm
  brew install ic-wasm
  ```

- `gzip`, to compress the WASM before it is installed. It is usually
  pre-installed.
- [icp-cli](https://github.com/dfinity/icp-cli), optional, if you build and
  deploy your canisters with it. It is the successor of `dfx`, which is no
  longer maintained. See the
  [icp-cli installation guide](https://github.com/dfinity/icp-cli/blob/main/docs/guides/installation.md).

The PocketIC server binary does not need to be installed: the harness downloads
it on first use. To use your own binary, set the `POCKET_IC_BIN` environment
variable to its path. Only Linux and macOS are supported.

A typical build of a canister looks like this:

```bash
cargo build -p my-canister --target wasm32-unknown-unknown --release
ic-wasm target/wasm32-unknown-unknown/release/my_canister.wasm -o my_canister.wasm shrink
gzip -k my_canister.wasm
```

### Usage

Add to your `Cargo.toml`:

```toml
[dev-dependencies]
pocket-ic-harness = "16" # pocket-ic-harness version matches pocket-ic version
```

Define your canisters:

```rust
use std::path::Path;

use candid::Encode;
use pocket_ic_harness::{Canister, PocketIcTestEnv};

#[derive(Debug, Clone, Hash, PartialEq, Eq)]
enum MyCanister {
    Backend,
}

impl Canister for MyCanister {
    fn as_path(&self) -> &Path {
        match self {
            MyCanister::Backend => Path::new("path/to/backend.wasm.gz"),
        }
    }

    fn all_canisters() -> &'static [Self] {
        &[Self::Backend]
    }

    fn init_arg(&self, _env: &PocketIcTestEnv<Self>) -> Vec<u8> {
        Encode!(&()).unwrap()
    }
}
```

An init argument can reference another canister, because every canister in
`all_canisters()` is created before any of them is installed:

```rust
fn init_arg(&self, env: &PocketIcTestEnv<Self>) -> Vec<u8> {
    match self {
        MyCanister::Backend => Encode!(&()).unwrap(),
        MyCanister::Frontend => {
            let backend = env.canister_id(&MyCanister::Backend);
            Encode!(&backend).unwrap()
        }
    }
}
```

Write tests with the proc-macro. Every canister is already installed:

```rust
#[pocket_ic_harness::test]
async fn test_my_canister(ctx: PocketIcTestEnv<MyCanister>) {
    let canister_id = ctx.canister_id(&MyCanister::Backend);
    // test your canister...
}
```

## License

Licensed under the MIT license. See [LICENSE](LICENSE) for details.
