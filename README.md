# Hurry Curry!

A cooperative 3D multiplayer game about cooking.

## Installation

The installation methods for end-users are listed on the
[game's website](https://hurrycurry.org). For information about building from
source, see the instructions below.

## Development / Documentation

The game is composed of individual components each has its own readme file:

- [Client](./client/README.md)
- [Server](./server/README.md)
- [Data](./data/README.md)
- [Test Client](./test-client/README.md)

The game protocol is outlined in [protocol.md](./protocol.md).

## Building

The high-level build system is Make. But Rust's Cargo is also used. There are is
a `all` target for everything and `all_<component>` for each component.

```sh
make all # Build everything
make all_{client,server,book,data,test_client} # Build only one component
make clean # Remove build files
```

### Dependencies

- General:
  - [Make](https://www.gnu.org/software/make/)
- Client:
  - [Godot](https://godotengine.org) (>=4.5)
  - [ffmpeg](https://ffmpeg.org)
- Server:
  - [Rustup](https://rustup.rs) (alternatively a Rust toolchain matching
    [rust-toolchain](./rust-toolchain))
- Data:
  - [Deno](https://deno.com) or [Node.js](https://nodejs.org) (if using node,
    pass `JSR=node` to Make)
  - [sed](https://www.gnu.org/software/sed)
- Test client:
  - [Rustup](https://rustup.rs)
  - [esbuild](https://esbuild.github.io/)
- Book export:
  - [Godot](https://godotengine.org) (>=4.5)
  - [Rustup](https://rustup.rs)
  - (Optional) [Graphviz](https://graphviz.org/)
  - (Optional) [Blender](https://blender.org/)

## Translation

If you want to help translate the project, you can use the
[Weblate](https://translate.codeberg.org/engage/hurrycurry/). All help is
appreciated.

[![Translation status](https://translate.codeberg.org/widget/hurrycurry/multi-auto.svg)](https://translate.codeberg.org/engage/hurrycurry/)

## Contributing

Contributions are appreciated, just open issues or PRs for the things you think
could be improved. AI generated work is not accepted, see
[Forgejo's Policy](https://codeberg.org/forgejo/governance/src/commit/a051445e27e6d87b90bc207980d18252dd89e2fc/AIAgreement.md)
for details.

For discussion regarding development, feel free to join our matrix room:
[#hurrycurry:metamuffin.org](https://matrix.to/#/#hurrycurry:metamuffin.org).

## License

AGPL-3.0-only; See [COPYING](./COPYING).
