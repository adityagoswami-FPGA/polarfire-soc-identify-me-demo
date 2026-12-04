# Run from this directory: vsim -c -do run.do
onerror {quit -code 1 -force}
set tests [pwd]
set repo [file dirname $tests]
set output [file join $repo build simulation]
file mkdir $output
cd $output
vlib work
if {![file exists modelsim.ini]} {
    vmap -c
}
vmap -modelsimini modelsim.ini work work
vlog -sv [file join $repo hdl Counter_4bit.v] [file join $tests counter_selfcheck.sv]
vsim -modelsimini modelsim.ini -voptargs=+acc -onfinish stop work.counter_selfcheck
run -all
if {[examine -radix decimal /counter_selfcheck/checks] != 55} {
    quit -code 1 -force
}
quit -code 0 -force
