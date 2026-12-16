{
  states,
  titlebarButtonDiameter,
  titlebarButtonSize,
}:
let
  buttonSelectors = cssClass: prefix: [
    "${prefix}headerbar button.titlebutton.${cssClass}"
    "${prefix}.titlebar button.titlebutton.${cssClass}"
    "${prefix}windowcontrols button.${cssClass}"
  ];
  buttons = {
    close = "close";
    minimize = "minimize";
    maximize = "maximize";
    # Both GTK versions keep the maximize class when the action is restore.
    restore = "maximize";
  };
  stateSelectors = {
    active = [ "" ];
    inactive = [ "" ];
    hover = [
      ":hover"
      ":focus"
    ];
    hover-inactive = [
      ":hover"
      ":focus"
    ];
    pressed = [ ":active" ];
    deactivated = [ ":disabled" ];
    deactivated-inactive = [ ":disabled" ];
  };
  backdropStates = [
    "inactive"
    "hover-inactive"
    "pressed"
    "deactivated-inactive"
  ];
  # For equal specificity, later states take precedence.
  stateOrder = [
    "active"
    "inactive"
    "hover"
    "hover-inactive"
    "pressed"
    "deactivated"
    "deactivated-inactive"
  ];
  buttonNames = builtins.attrNames buttons;
  stateNames = builtins.attrNames stateSelectors;
  withSuffix =
    selectors: suffixes:
    builtins.concatMap (selector: map (suffix: selector + suffix) suffixes) selectors;
  join = builtins.concatStringsSep ",\n";
  controls = builtins.concatMap (name: buttonSelectors name "") [
    "close"
    "minimize"
    "maximize"
  ];
  windowPrefix =
    name: backdrop:
    if backdrop then
      (if name == "restore" then "window.maximized:backdrop " else "window:backdrop ")
    else if name == "restore" then
      "window.maximized "
    else
      "";
  selectorsFor =
    name: state:
    let
      selectors =
        backdrop:
        withSuffix (buttonSelectors buttons.${name} (windowPrefix name backdrop)) stateSelectors.${state};
    in
    if state == "pressed" then
      selectors false ++ selectors true
    else
      selectors (builtins.elem state backdropStates);
  forButton =
    name:
    builtins.concatStringsSep "\n" (
      map (state: ''
        ${join (selectorsFor name state)} {
          background-image: url("buttons/${name}-${state}.svg");
        }
      '') stateOrder
    );
in
assert
  buttonNames == builtins.attrNames states
  || throw "Sequoia GTK window button selectors must match the shared button inventory";
assert
  builtins.sort builtins.lessThan stateOrder == stateNames
  && builtins.all (name: builtins.sort builtins.lessThan states.${name} == stateNames) buttonNames
  || throw "Sequoia GTK window button selectors and precedence must cover every shared button state";
''
  ${
    join (
      withSuffix controls [
        ""
        ":hover"
        ":active"
        ":disabled"
      ]
    )
  } {
    min-width: ${toString titlebarButtonSize}px;
    min-height: ${toString titlebarButtonSize}px;
    padding: 0;
    background-color: transparent;
    background-repeat: no-repeat;
    background-position: center;
    background-size: ${toString titlebarButtonDiameter}px ${toString titlebarButtonDiameter}px;
    border: 0;
    border-radius: 50%;
    box-shadow: none;
  }

  ${join (withSuffix controls [ " image" ])} {
    min-width: 0;
    min-height: 0;
    opacity: 0;
  }

  ${builtins.concatStringsSep "\n" (map forButton buttonNames)}
''
