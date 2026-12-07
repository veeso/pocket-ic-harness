# Publish all crates in dependency order
[group('publish')]
publish_all:
  cargo publish --locked
