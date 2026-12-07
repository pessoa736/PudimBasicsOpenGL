-- Ported from scripts/test_preload.sh
local T = dofile("tests/helper.lua")
local pb = T.require_pb()

local check = T.check

check("studio table exists", pb.studio ~= nil)
check("list_dir is function", type(pb.studio.list_dir) == "function")
check("get_file_modified_time is function", type(pb.studio.get_file_modified_time) == "function")
check("copy_file is function", type(pb.studio.copy_file) == "function")

-- list_dir on current directory should return files
local files = pb.studio.list_dir(".")
check("list_dir returns table", type(files) == "table")
check("list_dir has entries", #files > 0)

-- should find the built module (PudimBasicsGl.so, or .dll on Windows)
local MODULE = package.config:sub(1, 1) == "\\" and "PudimBasicsGl.dll" or "PudimBasicsGl.so"
local found_so = false
for _, f in ipairs(files or {}) do
    if f == MODULE then found_so = true end
end
check("list_dir finds the module", found_so)

-- list_dir on non-existent should return nil
local bad, err = pb.studio.list_dir("/non_existent_path_12345")
check("list_dir bad path returns nil", bad == nil)
check("list_dir bad path has error", type(err) == "string")

-- get_file_modified_time
local mtime = pb.studio.get_file_modified_time(MODULE)
check("mtime returns number", type(mtime) == "number")
check("mtime > 0", mtime > 0)

local bad_mtime = pb.studio.get_file_modified_time("non_existent_file_12345")
check("mtime bad file returns nil", bad_mtime == nil)

-- copy_file: create a temp file and copy it
local tmp_src = "/tmp/pudim_test_src.txt"
local tmp_dst = "/tmp/pudim_test_dst.txt"
local f = io.open(tmp_src, "w")
if f then
    f:write("pudim_test_data")
    f:close()
    local ok2, err2 = pb.studio.copy_file(tmp_src, tmp_dst)
    check("copy_file succeeds", ok2 == true)
    -- verify content
    local fc = io.open(tmp_dst, "r")
    if fc then
        local content = fc:read("*a")
        fc:close()
        check("copy_file content matches", content == "pudim_test_data")
    else
        check("copy_file content matches", false)
    end
    os.remove(tmp_src)
    os.remove(tmp_dst)
end

-- copy non-existent file
local ok3, err3 = pb.studio.copy_file("/non_existent_12345", "/tmp/x")
check("copy bad file fails", ok3 == false or ok3 == nil)
check("copy bad file has error", type(err3) == "string")

T.finish()
