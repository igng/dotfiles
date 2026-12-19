return {
	{
		"mfussenegger/nvim-dap",

		keys = {
			{
				"<F5>",
				function()
					require("dap").continue()
				end,
				desc = "Debug: Continue",
			},

			{
				"<F9>",
				function()
					require("dap").toggle_breakpoint()
				end,
				desc = "Debug: Toggle breakpoint",
			},

			{
				"<F10>",
				function()
					require("dap").step_over()
				end,
				desc = "Debug: Step over",
			},

			{
				"<F11>",
				function()
					require("dap").step_into()
				end,
				desc = "Debug: Step into",
			},

			{
				"<F12>",
				function()
					require("dap").step_out()
				end,
				desc = "Debug: Step out",
			},

			{
				"<leader>dt",
				function()
					require("dap").terminate()
				end,
				desc = "Debug: Terminate",
			},
		},

		config = function()
			local dap = require("dap")

			dap.defaults.fallback.terminal_win_cmd = "50vsplit new"

			-- C and C++: gdb 14+ speaks the Debug Adapter Protocol itself, so
			-- no separate adapter (codelldb, cpptools) is needed.
			dap.adapters.gdb = {
				type = "executable",
				command = "gdb",
				args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
			}

			dap.configurations.cpp = {
				{
					name = "Launch",
					type = "gdb",
					request = "launch",
					program = function()
						return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/build/", "file")
					end,
					cwd = "${workspaceFolder}",
				},
				{
					name = "Attach to process",
					type = "gdb",
					request = "attach",
					pid = function()
						return require("dap.utils").pick_process()
					end,
				},
			}

			dap.configurations.c = dap.configurations.cpp

			vim.fn.sign_define("DapBreakpoint", {
				text = "●",
				texthl = "DiagnosticError",
				linehl = "",
				numhl = "",
			})

			vim.fn.sign_define("DapStopped", {
				text = "▶",
				texthl = "DiagnosticWarn",
				linehl = "",
				numhl = "",
			})
		end,
	},
}
