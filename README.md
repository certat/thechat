# TheChat

TheChat is a derivative work of [Mattermost](https://mattermost.com) software.

TheChat is intended to be a minimal modification of the Mattermost software allowing work for teams
during transition to the official builds or in other situations when limitations in official builds
are not suitable.

It is distributed under the same licences as the Mattermost source. CERT.at does not offer any
support for TheChat.

## Compliance

We strictly follow the open-source license agreements and additional guidelines on preparing derivative work, especially:

* [Mattermost LICENSE.txt](https://github.com/mattermost/mattermost/blob/0c1b9fcb29d846612a85779098f25e2fb9d20d28/LICENSE.txt)
* [Mattermost licensing FAQ, Rebranding](https://docs.mattermost.com/product-overview/faq-license.html#rebranding) ([archived](https://web.archive.org/web/20261015075904/https://docs.mattermost.com/product-overview/faq-license#rebranding#rebranding),
* [trademark policy](https://mattermost.com/trademark-standards-of-use/) ([archived](https://web.archive.org/web/20260902105712/https://mattermost.com/trademark-standards-of-use/)),
* [mattermost/docs#1006](https://github.com/mattermost/docs/issues/1006) ([archived](https://web.archive.org/web/20240816192404/https://github.com/mattermost/docs/issues/1006)).

## Architecture

TheChat is currently built on top of the nixpkgs' `mattermost` and provides the chat server compliant
with the upstream license.

Changes:

- Users limit removed.
- Rebranding as "TheChat" to comply with branding guidelines. Note the copyright notice keeps original name, as required by guidelines.

## Use

You can use the nix flakes to install TheChat:

```nix
# flake inputs: thechat.url = "git+https://github.com/certat/thechat";
modules = [ thechat.nixosModules.default ./configuration.nix ];
```

See [examples/configuration.nix](examples/configuration.nix).

With Docker and an external PostgreSQL, see [examples/docker-compose.yml](examples/docker-compose.yml).

## Build and test

```sh
make lock                                          # nix flake lock, via nixos/nix in Docker
nix build .#checks.x86_64-linux.rebranded-source   # rebranding only, seconds
nix build .#thechat                                # full build, tens of minutes
nix flake check                                    # includes the NixOS VM test
make image                                         # Docker image, tagged thechat:<commit>
make image NIX_CORES=4 NIX_IMAGE=nixos/nix:<tag>
make sanity                                        # API smoke tests against that image
make fmt
```

## Dev stack

```sh
cd dev && cp .env.example .env && docker compose up --build
```

TheChat runs on http://localhost:8065, MailHog on http://localhost:8025. Credentials are in `.env`.
With Nix on the host, skip the image build:

```sh
nix build .#thechat --out-link result && nix build .#devTools --out-link result-devtools
cd dev && docker compose -f docker-compose.yml -f docker-compose.prebuilt.yml up
```

Reset with `docker compose down -v`.

## Legal

Mattermost is a trademark of Mattermost, Inc. TheChat is not affiliated with, endorsed by, or sponsored by Mattermost, Inc.

This repository, with the exceptions listed below, is licensed under the same terms as the
upstream `mattermost` server: GNU AGPL v3.0 (see upstream's [LICENSE.txt](https://github.com/mattermost/mattermost/blob/0c1b9fcb29d846612a85779098f25e2fb9d20d28/LICENSE.txt) for details).

### Logo

The logo image (`pkgs/thechat/thechat-mark.svg`) is adapted from
[Comments alt font awesome.svg](https://commons.wikimedia.org/wiki/File:Comments_alt_font_awesome.svg) by Dave Gandy
(Font Awesome), licensed [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
