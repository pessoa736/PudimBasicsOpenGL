-- pb.studio: files, folders and hot reload. See api/README.md.
return {
    name = "studio",
    summary = "Tools for building editors, studios, and exporters",
    classes = {
        {
            name = "Watcher",
            metatable = "PudimBasicsGl.Watcher",
            instance = "watcher",
            doc = "Tracks files for changes (hot reload). Made with `pb.studio.watch`.",
            methods = {
                {
                    name = "poll",
                    summary_pt = "Arquivos criados, alterados ou removidos desde o último poll",
                    doc = "Files added, changed or removed since the last poll (empty when nothing changed)",
                    returns = {
                        { "string[]" },
                    },
                },
                {
                    name = "add",
                    summary_pt = "Observa mais um arquivo ou pasta",
                    doc = "Watch one more file or directory",
                    params = {
                        { "path", "string" },
                    },
                },
            },
        },
    },
    functions = {
        {
            name = "list_dir",
            summary = "Returns a table of file names in the directory",
            summary_pt = "Lista os nomes dos arquivos de um diretório",
            doc = [[
List all files and folders in a **directory**.

Directory entries are returned with a trailing `"/"`.]],
            params = {
                { "path", "string", "Directory path to list" },
            },
            returns = {
                { "string[]?", "files", "List of file/folder names, or `nil` on failure" },
                { "string?", "err", "Error message if listing failed" },
            },
            example = [[
local files, err = pb.studio.list_dir(".")
if files then
    for _, name in ipairs(files) do print(name) end
end]],
        },
        {
            name = "get_file_modified_time",
            summary = "Get file modification timestamp (useful for hot-reload)",
            summary_pt = "Data de modificação (segundos)",
            doc = [[
Get the **last modified time** of a file (Unix timestamp).

Useful for **hot-reloading** assets when their file changes.]],
            params = {
                { "path", "string", "File path" },
            },
            returns = {
                { "integer?", "time", "Unix timestamp of last modification, or `nil` on failure" },
                { "string?", "err", "Error message if failed" },
            },
            example = [[
local mtime = pb.studio.get_file_modified_time("script.lua")
if mtime ~= last_mtime then reload() end]],
        },
        {
            name = "copy_file",
            summary = "Copy a file from src to dst",
            summary_pt = "Copia um arquivo",
            doc = [[
**Copy** a file from source to destination.

Useful for exporting or packaging game assets.]],
            params = {
                { "src", "string", "Source file path" },
                { "dest", "string", "Destination file path" },
            },
            returns = {
                { "boolean", "success", "`true` if copy succeeded" },
                { "string?", "err", "Error message if copy failed" },
            },
            example = "local ok, err = pb.studio.copy_file(\"assets/logo.png\", \"build/logo.png\")",
        },
        {
            name = "make_dir",
            summary = "Create a directory and its parents",
            summary_pt = "Cria um diretório e os pais que faltarem",
            doc = "Create a directory and any missing parents (like `mkdir -p`).",
            params = {
                { "path", "string" },
            },
            returns = {
                { "true|nil", "ok" },
                { "string?", "error" },
            },
        },
        {
            name = "exists",
            summary = "`true/false` plus `\"file\"` or `\"directory\"`",
            summary_pt = "`true/false` e `\"file\"` ou `\"directory\"`",
            params = {
                { "path", "string" },
            },
            returns = {
                { "boolean", "exists" },
                { "\"file\"|\"directory\"|nil", "kind" },
            },
        },
        {
            name = "watch",
            summary = "File watcher: `watcher:poll()` returns the files changed since the last poll",
            summary_pt = "Observa arquivos/pastas: `watcher:poll()` devolve os arquivos alterados desde a última chamada",
            doc = "Watch files and/or directories (one level deep) for changes.",
            params = {
                { "paths", "string|string[]" },
            },
            returns = {
                { "Watcher" },
            },
            example = [[
local watcher = pb.studio.watch({ ".", "shaders" })
while running do
    for _, path in ipairs(watcher:poll()) do
        if path:match("%.lua$") then package.loaded.game = nil; game = require("game") end
    end
    ...
end]],
        },
    },
}
