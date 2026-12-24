-- K: the LSP hover, plus where the symbol is defined and, for variables,
-- the nearest assignment above the cursor.
local M = {}

-- The open popup in this tab, if any (open_floating_preview marks its window
-- with focus_id).
local function popup()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.w[win].peek then
            return win
        end
    end
end

function M.open()
    -- K again closes the popup, or enters it if there is more to scroll to.
    local open = popup()
    if open then
        if vim.api.nvim_win_text_height(open, {}).all > vim.api.nvim_win_get_height(open) then
            vim.api.nvim_set_current_win(open)
        else
            vim.api.nvim_win_close(open, true)
        end
        return
    end

    local buf = vim.api.nvim_get_current_buf()
    local win = vim.api.nvim_get_current_win()
    local client = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" })[1]
    if not client then
        return vim.lsp.buf.hover()
    end

    local pos = vim.api.nvim_win_get_cursor(win)
    local params = vim.lsp.util.make_position_params(win, client.offset_encoding)

    -- The cursor moved while the server was answering.
    local function stale()
        return vim.api.nvim_get_current_win() ~= win
            or vim.api.nvim_get_current_buf() ~= buf
            or not vim.deep_equal(pos, vim.api.nvim_win_get_cursor(win))
    end

    -- Calls next(result), or next(nil) if the server can't answer.
    local function request(method, next)
        if not client:supports_method(method, buf) then
            return next(nil)
        end
        client:request(method, params, function(_, result)
            if not stale() then
                next(result)
            end
        end, buf)
    end

    local lines

    local function show()
        local float_buf, float_win = vim.lsp.util.open_floating_preview(lines, "markdown", {
            border = "rounded",
            max_width = 90,
            focus = false,
            focus_id = "peek",
        })
        -- Without this, K in the popup is the built-in one: it opens a man page.
        vim.keymap.set("n", "K", function()
            vim.api.nvim_win_close(float_win, true)
        end, { buffer = float_buf, desc = "Close" })
    end

    local function add_definition(def)
        local loc = def and (def[1] or def)
        local uri = loc and (loc.uri or loc.targetUri)
        if not uri then
            return
        end
        local range = loc.range or loc.targetSelectionRange
        local file = vim.fn.fnamemodify(vim.uri_to_fname(uri), ":~:.")
        vim.list_extend(lines, { "", ("Defined at `%s:%d`"):format(file, range.start.line + 1) })
    end

    -- Nearest in file order: branches, loops and calls taking the variable by
    -- reference are not followed.
    local function add_last_assignment(marks)
        local here, last = params.position, nil
        for _, mark in ipairs(marks or {}) do
            local from, to = mark.range.start, mark.range["end"]
            local above = from.line < here.line
                or (from.line == here.line and to.character < here.character)
            if mark.kind == vim.lsp.protocol.DocumentHighlightKind.Write
                and above
                and (not last or from.line > last) then
                last = from.line
            end
        end
        if not last then
            return
        end

        -- clangd's value is the initializer's, not the current one.
        for i, line in ipairs(lines) do
            lines[i] = line:gsub("^Value = ", "Initial value = ")
        end
        local text = vim.api.nvim_buf_get_lines(buf, last, last + 1, false)[1] or ""
        vim.list_extend(lines, {
            "",
            ("Last assigned: line %d"):format(last + 1),
            "```" .. vim.bo[buf].filetype,
            vim.trim(text),
            "```",
        })
    end

    request("textDocument/hover", function(hover)
        lines = hover and hover.contents
            and vim.lsp.util.convert_input_to_markdown_lines(hover.contents) or {}
        if vim.tbl_isempty(lines) then
            return vim.notify("No information available")
        end
        request("textDocument/definition", function(def)
            add_definition(def)
            request("textDocument/documentHighlight", function(marks)
                add_last_assignment(marks)
                show()
            end)
        end)
    end)
end

return M
