-- Copy or cut in one yazi, paste in another (e.g. two tmux splits)
require("session"):setup { sync_yanked = true }

-- Git status letters in the file list; signs and colours are in theme.toml
require("git"):setup { order = 1500 }
