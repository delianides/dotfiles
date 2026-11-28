-- luacheck: globals rex
-- Fork the Claude Code conversation in the focused pane into a split on the right.
local TERM = "com.superlogical.terminal"

-- A failed Rex call returns nil and an error message.
local function must(res, err)
	if err ~= nil then
		error(err, 0)
	end
	return res
end

rex.action({
	name = "claude_fork",
	title = "Fork Claude conversation",
	description = "Resume a fork of this pane's Claude session in a split on the right",
	category = "claude",
	keywords = "claude fork resume split agent",
	run = function(ctx)
		local fg = must(rex.block.call(TERM, "process", { block_id = ctx.block_id })).foreground
		if fg == nil or fg.argv0 ~= "claude" then
			error("the focused pane is not running claude", 0)
		end

		-- Claude Code records each running session at ~/.claude/sessions/<pid>.json.
		-- This is a Claude Code internal, not a documented interface.
		local f = io.open(os.getenv("HOME") .. "/.claude/sessions/" .. fg.pid .. ".json")
		if f == nil then
			error("no Claude session file for pid " .. fg.pid, 0)
		end
		local session = rex.json.decode(f:read("*a"))
		f:close()

		return must(rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side = "after",
			ratio = 0.5,
			focus = true,
			layout = rex.layout.block({
				flavor = TERM .. ".shell",
				label = "claude fork",
				options = {
					command = { "claude", "--resume", session.sessionId, "--fork-session" },
					cwd = fg.cwd,
				},
			}),
		}))
	end,
})

rex.bind("ctrl+a>shift+f", "claude_fork")
