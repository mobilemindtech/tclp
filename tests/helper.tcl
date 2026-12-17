# Tests run tclp as a user does, in a temporary folder. https://fake.test/ is
# redirected by git to local repositories, so no network is needed and nothing
# is written outside of the temporary folder.

package require tcltest

namespace import ::tcltest::*

set ::tclp_script [file normalize [file join [file dirname [info script]] .. tclp]]
set ::root [exec mktemp -d]

set fd [open $::root/gitconfig w]
puts $fd "\[user\]
  name = test
  email = test@example.com
\[url \"file://$::root/repos/\"\]
  insteadOf = https://fake.test/
  insteadOf = https://github.com/mobilemindtech/"
close $fd

set ::env(GIT_CONFIG_GLOBAL) $::root/gitconfig
set ::env(GIT_CONFIG_NOSYSTEM) 1

proc write_file {path contents} {
  file mkdir [file dirname $path]
  set fd [open $path w]
  puts $fd $contents
  close $fd
}

proc read_file {path} {
  set fd [open $path]
  set contents [read $fd]
  close $fd
  return $contents
}

# create repository $name, or a new commit on it, with files {path contents ...}
# and return the commit
proc repo {name files {tag ""}} {
  set dir $::root/repos/$name.git
  foreach {path contents} $files {
    write_file $dir/$path $contents
  }
  exec git -C $dir init -q
  exec git -C $dir add .
  exec git -C $dir commit -q --allow-empty -m change
  if {$tag ne ""} { exec git -C $dir tag $tag }
  exec git -C $dir rev-parse HEAD
}

# files of a pure tcl package
proc pkg_files {name} {
  list \
    pkgIndex.tcl "package ifneeded $name 1.0 \[list source \[file join \$dir lib.tcl\]\]" \
    lib.tcl "package provide $name 1.0"
}

# files of a pure tcl package with a version
proc versioned {name version} {
  list \
    pkgIndex.tcl "package ifneeded $name $version \[list source \[file join \$dir lib.tcl\]\]" \
    lib.tcl "package provide $name $version"
}

# create an empty project and enter it
proc project {yaml} {
  cd $::root
  file delete -force $::root/project
  write_file $::root/project/tclp.yaml $yaml
  cd $::root/project
}

# dependencies as name or name#ref
proc deps {args} {
  set yaml "app:\n  name: project\ndependencies:\n"
  foreach it $args {
    lassign [split $it #] name ref
    append yaml "  - https://fake.test/$name.git[expr {$ref eq "" ? "" : "#$ref"}]\n"
  }
  return $yaml
}

# run tclp and return its exit status, output in ::output
proc tclp {args} {
  run_cmd [list [info nameofexecutable] $::tclp_script {*}$args]
}

proc run_cmd {cmd} {
  if {[catch {exec {*}$cmd << "" 2>@1} ::output options]} {
    set code [dict get $options -errorcode]
    if {[lindex $code 0] eq "CHILDSTATUS"} { return [lindex $code 2] }
    return -1
  }
  return 0
}

# version of a package loaded through the generated deps.tcl
proc require {name} {
  exec [info nameofexecutable] << "source deps.tcl; puts \[package require $name\]"
}

# run "tclp pkg install" in empty global folders
proc tclp_global {args} {
  sys_reset
  tclp_pkg install {*}$args
}

# run "tclp pkg" with the global folders replaced by sandbox ones
proc tclp_pkg {args} {
  write_file $::root/global.tcl "
    package require yaml
    set ::tcl_library $::root/sys/lib
    foreach it \[::tcl::tm::path list\] { ::tcl::tm::path remove \$it }
    ::tcl::tm::path add $::root/sys/tm
    set argv [list [list pkg {*}$args]]
    set argc \[llength \$argv\]
    set argv0 $::tclp_script
    source $::tclp_script"
  if {[catch {exec [info nameofexecutable] $::root/global.tcl << "y\n" 2>@1} ::output]} {
    return 1
  }
  return 0
}

# files and folders in the global library
proc sys_libs {} {
  lsort [glob -nocomplain -tails -directory $::root/sys/lib *]
}

proc sys_reset {} {
  file delete -force $::root/sys
  write_file $::root/sys/lib/other/pkgIndex.tcl "# keep"
  write_file $::root/sys/tm/other/mod-1.0.tm "# keep"
}

proc finish {} {
  cd /
  file delete -force $::root
  cleanupTests
}
