device jtagport builtin
# Mode and uc_groups are set to the recommended values. Ensure to check help docs and change them accordingly.
iice new {IICE} -type regular
iice controller -iice {IICE} none
iice sampler -iice {IICE} -depth 128
iice clock -iice {IICE} -edge positive  {/clk}
breakpoints add -iice {IICE} -silent {/svbl_8/if_9/Counter_4bit.v:11,8}
breakpoints add -iice {IICE} -silent {/svbl_8/if_9/if_11/Counter_4bit.v:12}
breakpoints add -iice {IICE} -silent {/svbl_8/if_9/Counter_4bit.v:10}
signals add -iice {IICE} -silent -sample {/count}\
{/rst_n}
signals add -iice {IICE} -silent -sample -trigger {/enable}

