local agent = vim.fn.expand("~/.local/bin/agent")
if vim.fn.executable(agent) == 0 then
  agent = vim.fn.exepath("agent")
end

return {
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        ["markdownlint-cli2"] = {
          condition = function()
            return not vim.bo.filetype:find("Avante", 1, true)
          end,
        },
      },
    },
  },
  {
    "yetone/avante.nvim",
    -- LazyVim's default `make` needs cargo; download release libs instead.
    build = "bash ./build.sh 0.5.0",
    dependencies = {
      { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
    },
    init = function()
      -- Cursor ACP edits files on disk directly. Neovim only notices on
      -- FocusGained (e.g. Hyprland workspace switch) unless we poll.
      vim.opt.autoread = true

      local timer ---@type uv.uv_timer_t?
      local function avante_visible()
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
          if ft == "Avante" or ft == "AvanteInput" or ft:match("^Avante") or ft:match("%.Avante$") then
            return true
          end
        end
        return false
      end

      local function stop_timer()
        if not timer then
          return
        end
        timer:stop()
        timer:close()
        timer = nil
      end

      local function start_timer()
        if timer then
          return
        end
        timer = assert(vim.uv.new_timer())
        timer:start(
          200,
          200,
          vim.schedule_wrap(function()
            if not avante_visible() then
              stop_timer()
              return
            end
            pcall(vim.cmd, "checktime")
          end)
        )
      end

      vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter", "WinEnter" }, {
        group = vim.api.nvim_create_augroup("avante_autoread", { clear = true }),
        callback = function(ev)
          local ft = vim.bo[ev.buf].filetype
          if ft == "Avante" or ft == "AvanteInput" or ft:match("^Avante") or ft:match("%.Avante$") then
            start_timer()
          end
        end,
      })
    end,
    -- Ensure the new :Avante command can lazy-load the plugin.
    cmd = {
      "Avante",
      "AvanteAsk",
      "AvanteBuild",
      "AvanteChat",
      "AvanteClear",
      "AvanteEdit",
      "AvanteFocus",
      "AvanteModels",
      "AvanteRefresh",
      "AvanteShowRepoMap",
      "AvanteStop",
      "AvanteSwitchProvider",
    },
    -- Override LazyVim extras that still bind deprecated Avante* aliases.
    keys = {
      { "<leader>aa", "<cmd>AvanteAsk<CR>", desc = "Ask Avante" },
      { "<leader>ac", "<cmd>AvanteChat<CR>", desc = "Chat with Avante" },
      { "<leader>ae", "<cmd>AvanteEdit<CR>", desc = "Edit Avante", mode = { "n", "v" } },
      { "<leader>af", "<cmd>AvanteFocus<CR>", desc = "Focus Avante" },
      { "<leader>ah", "<cmd>Avante resume<CR>", desc = "Avante History" },
      { "<leader>am", "<cmd>Avante acp modes<CR>", desc = "Select ACP mode" },
      { "<leader>aM", "<cmd>Avante acp models<CR>", desc = "Select ACP model" },
      { "<leader>an", "<cmd>AvanteChatNew<CR>", desc = "New Avante Chat" },
      { "<leader>ap", false },
      { "<leader>ar", "<cmd>AvanteRefresh<CR>", desc = "Refresh Avante" },
      { "<leader>as", "<cmd>AvanteStop<CR>", desc = "Stop Avante" },
      { "<leader>at", "<cmd>Avante toggle<CR>", desc = "Toggle Avante" },
    },
    opts = {
      provider = "cursor",
      mode = "agentic",
      acp_providers = {
        cursor = {
          -- Absolute path: Hyprland-launched nvim often lacks ~/.local/bin on PATH,
          -- so vim.fn.exepath("agent") was empty and ACP never started.
          command = agent,
          args = { "acp" },
          auth_method = "cursor_login",
          env = {
            HOME = vim.env.HOME,
            PATH = vim.fn.expand("~/.local/bin") .. ":" .. (vim.env.PATH or ""),
          },
        },
      },
    },
  },
}
