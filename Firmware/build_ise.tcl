# Run inside an ISE 14.7 environment with: xtclsh build_ise.tcl
set sources [file dirname [file normalize [info script]]]
set build [file join $sources build_ise]
file mkdir $build
if {[llength [glob -nocomplain -directory $build *]]} {
    puts stderr "Choose a fresh build directory or move the existing build_ise aside."
    exit 1
}
foreach file {A500_IDE40_E02.xise A500_IDE40_E02.ucf a500_ide.v} {
    file copy [file join $sources $file] $build
}
cd $build
if {[catch {
    project open A500_IDE40_E02.xise
    process run "Generate Programming File" -force rerun_all
    set status [process get "Generate Programming File" status]
    puts "Generate Programming File: $status"
    if {![string match "up_to_date*" $status] || ![file exists a500_ide.jed] || [file size a500_ide.jed] == 0} {
        error "Inspect the ISE status and fitter/programming reports in $build."
    }
    project close
} msg]} {
    puts stderr $msg
    catch {project close}
    exit 1
}
puts "JEDEC and ISE reports: $build"
