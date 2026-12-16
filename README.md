# Dilki

A marketplace for one-to-one live voice and video calls with verified hosts, built for India first. Users buy diamonds and pay per minute of a call. Hosts earn diamonds and withdraw them as money.

**Status: before launch.** Flutter connects to real APIs for authentication, legal consent, normal-user onboarding, female-host onboarding through dashboard readiness, and host discovery with shared profile photos. Other product slices are still being integrated. The product is called Dilki. This repository and the design repository that `design/` points to still carry the former product name in their addresses until their owners rename them ([ADR-0002](docs/adr/0002-product-name-and-currency.md)).

## What is here

| Folder | What | State |
|---|---|---|
| [`apps/mobile`](apps/mobile) | Flutter app for Android and iOS | Authentication and onboarding use real APIs; later slices remain |
| [`apps/backend`](apps/backend) | NestJS api and worker | Authentication, profile/media and host onboarding implemented |
| [`apps/admin`](apps/admin) | Next.js admin workspace | Email/password + email OTP, Overview and host video reviews |
| [`apps/web`](apps/web) | Responsive public website | Landing page, draft policies, support, contact and deletion guidance |
| [`packages/contracts`](packages/contracts) | The API contract and generated clients | OpenAPI and Dart transport for implemented slices |
| [`infra`](infra) | Local VM, PostgreSQL and Valkey stack, deploy scripts | Local VM and stack run |
| `design` | The design set (SVG frames), a Git submodule | Pinned |
| [`docs`](docs) | Product, architecture, engineering, planning, decisions | See [`docs/README.md`](docs/README.md) |
| [`tools`](tools) | Scripts that check this repository | In use |

The full layout and its rules are in [`docs/engineering/repo-structure.md`](docs/engineering/repo-structure.md).

## Get started

```bash
git clone --recurse-submodules https://github.com/RahulMirji/Frndu.git
cd Frndu
make doctor     # which tools you have, and which you still need
make help       # every command
```

If you cloned without `--recurse-submodules`, run `git submodule update --init design`. Only the design tools need it.

| To | Do |
|---|---|
| Run the app | Follow [`apps/mobile/README.md`](apps/mobile/README.md) |
| Run the admin workspace | Follow [`apps/admin/README.md`](apps/admin/README.md) |
| Run the public website | Follow [`apps/web/README.md`](apps/web/README.md) |
| Run PostgreSQL and Valkey on your Mac | Create the VM with [`docs/infra/01-local-vm.md`](docs/infra/01-local-vm.md), then `make stack-up` |
| Check a change before a pull request | `make check`, and `make mobile-check` if you changed the app |
| Learn the product and the architecture | [`docs/README.md`](docs/README.md) |

## Working here

[`CONTRIBUTING.md`](CONTRIBUTING.md) covers branches, commit messages and pull requests. [`SECURITY.md`](SECURITY.md) says how to report a vulnerability and what must never be committed.

## Licence

A private repository. All rights reserved. No licence is granted to anyone outside the project team.
