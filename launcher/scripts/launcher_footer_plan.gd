class_name LauncherFooterPlan
extends RefCounted
## Footer button hierarchy for one launcher scenario (UI spec §0.8): exactly one Primary action,
## at most one scenario-specific second action and the action that takes keyboard focus.

enum Action {
	NONE,
	LAUNCH,
	INSTALL,
	CANCEL,
	RETRY,
	ROLLBACK,
}

enum Style {
	PRIMARY,
	SECONDARY,
	GHOST,
}

var primary: Action = Action.LAUNCH
var secondary: Action = Action.NONE
var secondary_style: Style = Style.SECONDARY
var focus: Action = Action.LAUNCH


static func make(
	p_primary: Action,
	p_secondary: Action,
	p_secondary_style: Style,
	p_focus: Action,
) -> LauncherFooterPlan:
	var plan: LauncherFooterPlan = LauncherFooterPlan.new()
	plan.primary = p_primary
	plan.secondary = p_secondary
	plan.secondary_style = p_secondary_style
	plan.focus = p_focus
	return plan


## Style of `action` in this plan; actions outside the plan are tertiary (Ghost).
func style_of(action: Action) -> Style:
	if action == primary:
		return Style.PRIMARY
	if action == secondary:
		return secondary_style
	return Style.GHOST
