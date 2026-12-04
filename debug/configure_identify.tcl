# Run explicitly in Synplify Pro's Tcl console, not in the Libero Tcl console.
# This configures only this repository's generated synthesis project.
set repo [file dirname [file dirname [file normalize [info script]]]]
set project [file join $repo build libero synthesis counter_4bit_syn.prj]
set definition [file join $repo debug identify.idc]
if {![file isfile $project] || ![file isfile $definition]} {
    error "Create the Libero project and open its Synthesize tool before configuring Identify."
}
project -load $project
impl -active identify
add_file -ident_constraint $definition
set_option -identify_debug_mode 1
set_option -ident_constraint $definition
project -save
puts "Identify configuration registered. Run the Instrumentor and review probes before synthesis."
