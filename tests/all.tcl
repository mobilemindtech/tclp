package require tcltest

namespace import ::tcltest::*

configure -testdir [file normalize [file dirname [info script]]] {*}$argv

exit [string is true -strict [runAllTests]]
