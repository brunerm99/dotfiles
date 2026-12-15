-- Keep Omarchy's services. The launcher hides its bar only after Quickshell loads.
o.exec_on_start("$HOME/.config/quickshell/scripts/start-sidebar")

hl.layer_rule({
  name = "workbench-shell-blur",
  match = { namespace = "^workbench-shell$" },
  blur = true,
  ignore_alpha = 0.5,
  no_anim = true,
})
