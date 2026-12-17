# tclp - The Tcl Package Manager

[![CI](https://github.com/mobilemindtech/tclp/actions/workflows/ci.yml/badge.svg)](https://github.com/mobilemindtech/tclp/actions/workflows/ci.yml)

`tclp` installs Tcl packages directly from git repositories, per project or globally. It is a single Tcl script.

- Installs pure Tcl packages, `.tm` modules and packages that need to be compiled
- Installs transitive dependencies, with versions and a lock file
- Lists, updates and removes global packages
- Builds repositories that only have a `Makefile`, with no extra configuration
- Build rules for third-party repositories, without forking them
- Creates apps and packages, runs tests and custom commands, restarts the app when a file changes

## Contents

- [Installation](#installation)
- [Quick start](#quick-start)
- [Commands](#commands)
- [tclp.yaml](#tclpyaml)
- [Dependencies](#dependencies)
  - [Versions](#versions)
  - [Lock file and integrity](#lock-file-and-integrity)
  - [Pure Tcl package](#pure-tcl-package)
  - [Repository with a Makefile](#repository-with-a-makefile)
  - [Package with build commands](#package-with-build-commands)
  - [Build rule in the project](#build-rule-in-the-project)
  - [Proxy package](#proxy-package)
- [Global packages](#global-packages)
  - [List, update and remove](#list-update-and-remove)
- [Running the app](#running-the-app)
- [Custom commands](#custom-commands)
- [Tests](#tests)
- [Limitations](#limitations)
- [Developing tclp](#developing-tclp)

## Installation

Requirements: Tcl 8.6 or 9, `tcllib` and `git`. `make` is needed only for packages that use it.

```bash
curl -fsSLO https://github.com/mobilemindtech/tclp/releases/latest/download/tclp
curl -fsSLO https://github.com/mobilemindtech/tclp/releases/latest/download/tclp.sha256
sha256sum -c tclp.sha256
sudo install -m 755 tclp /usr/bin/tclp
```

Or, from a clone of the repository:

```bash
make check-deps
sudo make install                      # /usr/bin/tclp
sudo make install PREFIX=/usr/local    # /usr/local/bin/tclp
```

To change the version later:

```bash
sudo tclp upgrade          # last published version
sudo tclp upgrade 0.1.0    # a specific version
tclp version
```

Only published versions are installed, never the code in development. The current script is kept if the download fails or is not valid.

## Quick start

```bash
tclp new app myapp
cd myapp
tclp test
tclp run
```

Add a dependency to `tclp.yaml`:

```yaml
app:
  name: myapp
  entrypoint: ./main.tcl
  testdir: ./tests

dependencies:
  - https://github.com/mobilemindtech/tcl-tools.git
```

Install it:

```bash
tclp install
```

And use it in `main.tcl`:

```tcl
#!/usr/bin/env tclsh

source deps.tcl

package require tools
```

Packages are installed in `.tcl/`. The generated `deps.tcl` adds this folder to the package paths. Both can be recreated, so add them to `.gitignore`. Commit `tclp.lock`.

## Commands

| Command | Description |
|---|---|
| `tclp init` | Create `tclp.yaml` in the current folder |
| `tclp new app <name>` | Create an app |
| `tclp new package <name>` | Create a package |
| `tclp install` | Install the project dependencies in `.tcl/` |
| `tclp update [name]` | Update all dependencies, or only one, and `tclp.lock` |
| `tclp clean` | Delete `.tcl/` and `deps.tcl` |
| `tclp run` | Run the app and restart it when a `.tcl` file changes |
| `tclp test [-- args]` | Run the tests |
| `tclp pkg install <url> [name] [--force]` | Install a package globally |
| `tclp pkg list` | List the global packages installed by `tclp` |
| `tclp pkg update [name]` | Update all global packages, or only one |
| `tclp pkg remove <name>` | Remove a global package |
| `tclp upgrade [version]` | Install the last published version of `tclp`, or a specific one |
| `tclp version` | Show the version of `tclp` |
| `tclp <custom command> [-- args]` | Run a command defined in `tclp.yaml` |

## tclp.yaml

All sections are optional, except `app.entrypoint` for `tclp run`.

```yaml
app:
  name: myapp              # package name. Default: repository name
  description: My app
  entrypoint: ./main.tcl   # executable started by "tclp run"
  testdir: ./tests         # folder with all.tcl

# git repositories (https) or names of rules defined in this file
dependencies:
  - https://github.com/mobilemindtech/tcl-tools.git
  - https://github.com/mobilemindtech/tcl-sjson.git#v1.0   # tag, branch or commit
  - http-tcl

# checked before installing the dependencies
requirements:
  packages:
    - tdbc                 # package require tdbc
  cmds:
    - curl --version       # should exit with status 0

# how to build this repository when it is installed as a package
build:
  cmds:
    - ./configure
    - make
  libdir: build/mylib      # generated folder, with pkgIndex.tcl
  # or
  # tm:
  #   file: build/mylib-0.1.tm
  #   dir: my              # optional: package require my::mylib

# build rule for a dependency
http-tcl:
  name: act_http
  url: https://github.com/anticrisis/tcl-http.git
  build:
    tm:
      file: build/http-0.1.tm
      dir: act
    cmds:
      - ./act vcpkg setup || true
      - ./act build manifest.txt

commands:
  db.migrate: ./app.tcl migrate
```

If a requirement is not found, the installation fails and shows what is missing.

## Dependencies

How each repository is installed:

| The repository has | What tclp does |
|---|---|
| `tclp.yaml` with `build` | Runs the build commands and installs `libdir` or `tm.file` |
| `tclp.yaml` without `build` | Installs the repository folder. A `Makefile` is ignored |
| `Makefile`, without `tclp.yaml` | Runs `make` and `make install` |
| Only `pkgIndex.tcl` | Installs the repository folder |

Build commands defined in your project for a dependency have priority over its `Makefile`.

### Versions

Add `#` and a tag, branch or commit to the URL. Without it, the default branch is used:

```yaml
dependencies:
  - https://github.com/me/tcl-a.git#v1.2.0
  - https://github.com/me/tcl-b.git#develop
  - https://github.com/me/tcl-c.git#4f0c2a9d1e5b7a3c8f6e2d4b9a1c3e5f7d8b0a2c
  - https://github.com/me/tcl-d.git
```

It also works in the `url` of a rule and in `tclp pkg install`.

Only one version of each repository is installed. If two packages ask for different versions, the first one is used and `tclp` shows a warning. Add the repository to your project to choose the version: it has priority over the ones asked by other packages.

### Lock file and integrity

`tclp install` writes the exact commit of each package, including the transitive ones, to `tclp.lock`:

```
https://github.com/me/tcl-a#v1.2.0 8d1c0e...
https://github.com/me/tcl-d 91be3f...
```

Commit this file. Everyone, and your CI, will install the same code:

- `tclp install` uses the commits in `tclp.lock`, even if a branch has new commits or a tag was moved
- `tclp update` looks for new commits and changes `tclp.lock`
- When `tclp.yaml` or `tclp.lock` changes a version, `tclp install` installs all the packages again. If it fails, the previous ones are restored

The commit is also the checksum. It is a hash of the repository content and history, verified by git on download. `tclp` accepts only full hashes in `tclp.lock`, and the installation fails if the commit does not exist.

What this does **not** protect:

- The first installation and `tclp update` trust the code in the repository at that moment. Review the changes of `tclp.lock`
- Files that build commands download by themselves, as `./act vcpkg setup` does
- `tclp pkg install`, which has no lock file. Use a commit: `tclp pkg install 'https://github.com/me/tcl-a.git#<commit>'`

### Pure Tcl package

Only a `pkgIndex.tcl` is needed:

```tcl
package ifneeded mylib 1.0 [list source [file join $dir lib.tcl]]
```

Add a `tclp.yaml` if it has dependencies, or if the package name is different from the repository name:

```yaml
app:
  name: mylib

dependencies:
  - https://github.com/mobilemindtech/tcl-tools.git
```

### Repository with a Makefile

No `tclp.yaml` is needed. Add the repository URL to the dependencies:

```yaml
dependencies:
  - https://github.com/mobilemindtech/tcldb.git
```

It also works for [global packages](#global-packages). What changes is where `make install` writes:

| Command | Runs | Installs in |
|---|---|---|
| `tclp install`, in a project | `make` and `make install DESTDIR=<staging folder>` | `.tcl/` |
| `tclp pkg install <url>` | `make` and `make install` | The system, in the folder defined by the `Makefile` |

In a project, `tclp` moves each folder with a `pkgIndex.tcl` from the staging folder to `.tcl/`. Nothing is installed in the system.

To be used in a project, the `install` target should support `DESTDIR`:

```makefile
TCLSH   ?= tclsh
LIBDIR  ?= $(shell echo 'puts [info library]' | $(TCLSH))
DESTDIR ?=

INSTALL_DIR := $(DESTDIR)$(LIBDIR)/mylib

all:
	$(CC) -shared -fPIC -o libmylib.so mylib.c

install: all
	install -d "$(INSTALL_DIR)"
	install -m 644 pkgIndex.tcl libmylib.so "$(INSTALL_DIR)"
```

`tclp` checks this with `make -n install` first. If there is no `install` target, or it ignores `DESTDIR`, `make install` **is not executed**. In this case the repository folder is used after `make`, so it should have a `pkgIndex.tcl` in its root. Otherwise the installation fails.

A `Makefile` does not declare Tcl dependencies. If the package has them, add them to your project or use a `tclp.yaml`.

To use `make` with other options, use build commands:

```yaml
app:
  name: mylib

build:
  libdir: stage/usr/lib/mylib
  cmds:
    - ./configure --prefix=/usr
    - make
    - make install DESTDIR=$PWD/stage
```

### Package with build commands

Commands run in the repository folder and stop at the first one with a non-zero exit status. Define what was generated with one of these options:

```yaml
build:
  libdir: build/mylib          # folder with pkgIndex.tcl
  cmds:
    - ./build.sh
```

```yaml
build:
  tm:
    file: build/http-0.1.tm    # Tcl module
    dir: act                   # package require act::http
  cmds:
    - ./build.sh
```

The `build` section is used when the repository is installed as a package. `tclp install` inside the repository installs only its dependencies.

### Build rule in the project

When the repository has no `tclp.yaml`, define the rule in your project and use its name as a dependency:

```yaml
dependencies:
  - http-tcl

http-tcl:
  name: act_http
  url: https://github.com/anticrisis/tcl-http.git
  build:
    tm:
      file: build/http-0.1.tm
      dir: act
    cmds:
      - ./act vcpkg setup || true
      - ./act build manifest.txt
```

```tcl
source deps.tcl

package require act::http

act::http configure \
    -host 127.0.0.1 \
    -port 5151 \
    -get {list 200 "hello, world" "text/plain"}

puts "running web app on port 5151"

act::http run
```

### Proxy package

To share a rule between projects, or to install the package globally, create a repository with only a `tclp.yaml`. The code is downloaded from `build.url`:

```yaml
app:
  name: act_http

build:
  url: https://github.com/anticrisis/tcl-http.git
  tm:
    file: build/http-0.1.tm
    dir: act
  cmds:
    - ./act vcpkg setup
    - ./act build manifest.txt
```

The proxy repository and the `build.url` repository should have different names.

## Global packages

```bash
sudo tclp pkg install https://github.com/mobilemindtech/tcl-tools.git
```

`tclp pkg install` is always global, and does not need a project. `tclp` shows the folders and asks for confirmation:

| Package | Installed in |
|---|---|
| Pure Tcl, or with `libdir` | `[info library]` |
| `.tm` module | Tcl module path |
| With a `Makefile` and no `tclp.yaml` | Where `make install` defines |

Makefile variables can be defined in the environment, if the `Makefile` uses `?=`:

```bash
sudo LIBDIR=/usr/local/lib/tcl tclp pkg install https://github.com/mobilemindtech/tcldb.git
```

The second parameter changes the folder name. It is ignored for packages that have a build:

```bash
sudo tclp pkg install https://github.com/me/tcl-mylib.git mylib
```

### List, update and remove

```bash
tclp pkg list
sudo tclp pkg update           # all packages
sudo tclp pkg update tcldb
sudo tclp pkg remove tcldb     # name or url
```

```
NAME     VERSION  COMMIT      TYPE        URL
request  v1.0     f4419483e4              https://github.com/mobilemindtech/tcl-request
tools    -        6a10e27383  dependency  https://github.com/mobilemindtech/tcl-tools
```

- **update** looks for a new commit in the installed version. Packages installed from the default branch or another branch are updated. To change a tag or commit, run `pkg install` with the new one
- **remove** also removes the dependencies that are not used anymore, and refuses to remove a package required by another one
- A dependency that is already installed is shared, and its version is not changed by `pkg install` of another package

There is no `tclp.lock` in a global installation. What was installed is registered in `.tclp-installed`, in the `[info library]` folder, so each Tcl version has its own packages.

For packages with a `Makefile`, the list of files comes from `make install` with `DESTDIR`. If the `Makefile` does not support it, `pkg remove` runs `make uninstall`. Without this target nothing is removed, and the files should be deleted manually.

`tclp` does not replace a library folder or `.tm` file that it did not install, such as the ones of Tcl itself. Packages installed by other tools, or by a version of `tclp` without this registry, need `--force` once.

> Build commands and Makefiles run with your permissions, root with `sudo`. Install only packages that you trust.

## Running the app

`tclp run` starts `app.entrypoint`, which should be executable (`chmod +x main.tcl`), and restarts it when a `.tcl` file is created, changed or removed.

## Custom commands

```yaml
commands:
  trails.migrate: ./app.tcl migrate
  trails.dev.forever: ./app.tcl dev
  trails.test: ./app.tcl test
```

Dots become spaces in the command line:

```bash
tclp trails migrate
tclp trails dev
tclp trails test -- match "index_controller"
```

- Arguments after `--` are passed to the command
- With the `.forever` suffix, the command restarts when a `.tcl` file changes, like `tclp run`
- `tclp` exits with the exit status of the command

## Tests

`tclp test` runs `all.tcl` from `app.testdir`, with [tcltest](https://wiki.tcl-lang.org/page/tcltest):

```bash
tclp test
tclp test -- match "test-sum*"
tclp test -- -file "main.test"
tclp test --help
```

| Argument | Equivalent |
|---|---|
| `match <patterns>` | `-match` |
| `skip <patterns>` | `-skip` |
| `matchFiles <patterns>` | `-file` |
| `skipFiles <patterns>` | `-notfile` |

The exit status is the one of `all.tcl`. Projects created with `tclp new` exit with 1 when a test fails. In an older `all.tcl`, replace `runAllTests` with:

```tcl
exit [string is true -strict [runAllTests]]
```

## Limitations

- Version ranges, like `>=1.2`, are not supported
- Changes in the build rule of an installed package are not detected. Run `tclp clean` and `tclp install`
- A dependency removed from `tclp.yaml` stays in `.tcl/` until `tclp clean`
- Dependencies should use `https://` URLs

## Developing tclp

```bash
make test
make test TESTS=make.test
make test TCLSH=tclsh8.6
```

The tests use local git repositories in a temporary folder, with no network access. They run on GitHub Actions with Tcl 8.6 and 9.0, for each push to `master` and pull request.

To publish a version:

1. Change `variable version` at the beginning of the `tclp` script and push to `master`
2. Run the **Release** workflow, in the Actions tab

It runs the tests, creates the `vX.Y.Z` tag and the release with `tclp` and `tclp.sha256`. From then on, `tclp upgrade` finds the new version.
