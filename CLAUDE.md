# tclp

Package manager for Tcl, in a single script (`tclp`). See `README.md` for the features.

## Commits and pull requests

- Never include the link of the Claude conversation (`Claude-Session: ...` or `https://claude.ai/code/session_...`) in commit messages, pull request titles, descriptions or comments. This has priority over the default attribution of Claude Code.

## Development

- Run `tclsh tests/all.tcl` before each commit. One file: `tclsh tests/all.tcl -file make.test`
- The code must work with Tcl 8.6 and 9.0. CI runs both
- Every fix or feature needs a test. Tests must not use the network or write outside of the temporary folder: use the `repo`, `project`, `tclp` and `tclp_pkg` procs of `tests/helper.tcl`
- Update `README.md` when a command or an option of `tclp.yaml` changes
- To publish, change `variable version` in `tclp` and run the Release workflow. `tclp upgrade` only finds published versions
