# Recreate only the active bare-counter design, not the unused PLL SmartDesign.
set repo [file dirname [file dirname [file normalize [info script]]]]
set project [file join $repo build libero]
if {[file exists $project]} {
    error "Build output already exists; archive it before creating a fresh project: $project"
}
foreach dependency {hdl/Counter_4bit.v constraints/user.pdc tests/counter_tb.v debug/identify.idc} {
    if {![file isfile [file join $repo $dependency]]} {
        error "Missing repository dependency: $dependency"
    }
}
new_project -location $project -name {counter_demo} \
    -hdl {VERILOG} -family {PolarFireSoC} -die {MPFS095T} \
    -package {FCSG325} -speed {-1} -die_voltage {1.0} -part_range {EXT} \
    -use_enhanced_constraint_flow 1 -ondemand_build_dh 1 \
    -instantiate_in_smartdesign 0
project_settings -verilog_mode {SYSTEM_VERILOG} -vhdl_mode {VHDL_2008}
import_files -hdl_source [file join $repo hdl Counter_4bit.v] -library {work}
import_files -stimulus [file join $repo tests counter_tb.v] -library {work}
import_files -io_pdc [file join $repo constraints user.pdc]
build_design_hierarchy
set_root -module {counter_4bit::work}
configure_tool -name {SYNTHESIZE} -params {CREATE_IMPLEMENTATION_IDENTIFY:identify}
configure_tool -name {SYNTHESIZE} -params {ACTIVE_IMPLEMENTATION:identify}
organize_tool_files -tool {PLACEROUTE} \
    -file [file join $project constraint io user.pdc] \
    -module {counter_4bit::work} -input_type {constraint}
# The original active design had no associated timing SDC.
configure_tool -name {PLACEROUTE} -params {TDPR:false} -params {REPAIR_MIN_DELAY:false}
save_project
close_project
puts "COUNTER_PROJECT_CREATED: [file join $project counter_demo.prjx]"
