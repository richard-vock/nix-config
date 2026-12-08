-- Overseer template provider for the local Unreal Engine source build.
--
-- Ported from the Windows config (AppData/Local/nvim/lua/overseer/template/unreal.lua).
-- Two things change on this host:
--
-- * Engine discovery: there is no registry on Linux. The Windows code read
--   HKLM InstalledDirectory and the HKCU "...Unreal Engine\Builds" key. The
--   equivalents here are env vars, ~/.config/EpicGameBuildings.json (the file
--   Epic's Linux Setup.sh writes in place of that registry key), known source
--   checkouts, and a `<root>/Engine/Build/Build.version` match against the
--   project's EngineAssociation.
-- * Execution: UE needs an FHS/glibc environment (bundled Clang + .NET SDK,
--   CEF, X11/Vulkan, host GPU driver). None of that is on a NixOS system PATH,
--   so every task runs through the engine's repo-local FHS flake in
--   <engine>/nix (see <engine>/nix/README.md). If that flake is absent, the
--   task runs directly (e.g. a non-NixOS host).
--
-- overseer auto-discovers rtp:lua/overseer/template/**/*.lua, so no
-- `templates = {...}` registration is needed (that option is unused upstream).

local overseer = require("overseer")

-- Known engine checkouts on this host, in preference order. Env vars
-- (UE_ROOT, UE_ENGINE_ROOT, UNREAL_ENGINE_ROOT) and Epic's registered builds
-- are checked before these.
local ENGINE_ROOT_CANDIDATES = {
  "/home/richard/source/ue/engine",
  "~/UnrealEngine",
  "~/UnrealEngine*",
  "/opt/UnrealEngine*",
}

local BUILD_SCRIPT = "Engine/Build/BatchFiles/Linux/Build.sh"
local EDITOR_BINARY = "Engine/Binaries/Linux/UnrealEditor"

---@param path string
---@return boolean
local function exists(path)
  if type(path) ~= "string" or path == "" then
    return false
  end
  return vim.uv.fs_stat(vim.fs.normalize(path)) ~= nil
end

---Read a JSON file, tolerating the UTF-8 BOM that Windows tooling adds.
---@param path string
---@return nil|table
local function read_json(path)
  if not exists(path) then
    return nil
  end

  local ok, decoded = pcall(function()
    local text = table.concat(vim.fn.readfile(vim.fn.expand(path)), "\n")
    return vim.json.decode((text:gsub("^\239\187\191", "")))
  end)

  if ok and type(decoded) == "table" then
    return decoded
  end

  return nil
end

---@param root string
---@return boolean
local function is_engine_root(root)
  return exists(root)
    and exists(vim.fs.joinpath(root, BUILD_SCRIPT))
    and exists(vim.fs.joinpath(root, EDITOR_BINARY))
end

---"5.8" for a 5.8.x checkout, used to match a project's EngineAssociation.
---@param root string
---@return nil|string
local function engine_version(root)
  local version = read_json(vim.fs.joinpath(root, "Engine/Build/Build.version"))

  if version and version.MajorVersion and version.MinorVersion then
    return tostring(version.MajorVersion) .. "." .. tostring(version.MinorVersion)
  end

  return nil
end

---~/.config/EpicGameBuildings.json: Linux stand-in for the Windows
---HKCU\SOFTWARE\Epic Games\Unreal Engine\Builds registry key.
---@return string[]
local function registered_builds()
  local config_dir = vim.env.XDG_CONFIG_HOME
    or (vim.env.HOME and vim.fs.joinpath(vim.env.HOME, ".config"))
  local builds = config_dir and read_json(vim.fs.joinpath(config_dir, "EpicGameBuildings.json"))
  local roots = {}

  if builds then
    for _, value in pairs(builds) do
      if type(value) == "string" then
        table.insert(roots, value)
      end
    end
  end

  return roots
end

---@return string[]
local function engine_root_candidates()
  local candidates = {}

  for _, var in ipairs({ "UE_ROOT", "UE_ENGINE_ROOT", "UNREAL_ENGINE_ROOT" }) do
    table.insert(candidates, vim.env[var])
  end

  for _, root in ipairs(registered_builds()) do
    table.insert(candidates, root)
  end

  for _, pattern in ipairs(ENGINE_ROOT_CANDIDATES) do
    -- Glob so version-suffixed checkouts (~/UnrealEngine-5.4.1) are found.
    -- With expand=true vim.fn.glob() returns a list, empty when nothing matches.
    local expanded = vim.fn.glob(vim.fn.expand(pattern), false, true)
    vim.list_extend(candidates, expanded)
  end

  return candidates
end

---Windows resolved the engine from the registry; on Linux pick the first valid
---checkout, preferring one whose version matches the project's EngineAssociation.
---@param engine_association nil|string
---@return nil|string
local function engine_root(engine_association)
  local fallback

  for _, candidate in ipairs(engine_root_candidates()) do
    local root = candidate and vim.fs.normalize(candidate)

    if root and is_engine_root(root) then
      if engine_association and engine_version(root) == engine_association then
        return root
      end
      fallback = fallback or root
    end
  end

  return fallback
end

---@param uproject string
---@return nil|string
local function project_engine_association(uproject)
  local project = read_json(uproject)

  if project and type(project.EngineAssociation) == "string" and project.EngineAssociation ~= "" then
    return project.EngineAssociation
  end

  return nil
end

---@return nil|string
local function find_uproject()
  local dir = vim.fn.getcwd()

  while dir do
    local projects = vim.fn.globpath(dir, "*.uproject", false, true)

    if #projects > 0 then
      return projects[1]
    end

    local parent = vim.fs.dirname(dir)

    if not parent or parent == dir then
      break
    end

    dir = parent
  end

  return nil
end

---Run a task inside the engine's repo-local FHS environment.
---The FHS app forwards its arguments straight to bash, so `exec "$0" "$@"`
---keeps the real command in argv: no shell quoting of paths or UBT switches.
---@param root string
---@param spec { cmd: string, args: string[] }
---@return { cmd: string, args: string[] }
local function in_fhs(root, spec)
  if not exists(vim.fs.joinpath(root, "nix/flake.nix")) then
    return spec
  end

  local args = { "run", "path:" .. vim.fs.normalize(root) .. "/nix#default", "--", "-c", 'exec "$0" "$@"', spec.cmd }

  return { cmd = "nix", args = vim.list_extend(args, spec.args) }
end

return {
  generator = function(_)
    local uproject = find_uproject()

    if not uproject then
      return "Not inside an Unreal project"
    end

    local engine_association = project_engine_association(uproject)
    local ue_root = engine_root(engine_association)

    if not ue_root then
      return "Could not find a local Unreal Engine installation for " .. uproject
    end

    local project_dir = vim.fs.dirname(uproject)
    local target = vim.fn.fnamemodify(uproject, ":t:r") .. "Editor"
    local build_script = vim.fs.joinpath(ue_root, BUILD_SCRIPT)
    local editor = vim.fs.joinpath(ue_root, EDITOR_BINARY)

    local function build_definition()
      local spec = in_fhs(ue_root, {
        cmd = "bash",
        args = {
          build_script,
          target,
          "Linux",
          "Development",
          "-project=" .. uproject,
          "-WaitMutex",
          -- Keep UnrealBuildTool and the ShaderCompileWorker current; both are
          -- cheap no-ops when already built.
          "-buildubt",
          "-buildscw",
        },
      })

      return {
        name = "Unreal: Build Editor",
        cmd = spec.cmd,
        args = spec.args,
        cwd = project_dir,
        components = { "default" },
      }
    end

    local function run_definition()
      local spec = in_fhs(ue_root, { cmd = editor, args = { uproject } })

      return {
        name = "Unreal: Run Editor",
        cmd = spec.cmd,
        args = spec.args,
        cwd = project_dir,
        components = { "default" },
      }
    end

    local function clang_database_definition()
      local spec = in_fhs(ue_root, {
        cmd = "bash",
        args = {
          build_script,
          "-Mode=GenerateClangDatabase",
          target,
          "Linux",
          "Development",
          "-project=" .. uproject,
          -- clangd searches ancestor directories of the project sources.
          "-OutputDir=" .. project_dir,
        },
      })

      return {
        name = "Unreal: Generate Clang Database",
        cmd = spec.cmd,
        args = spec.args,
        cwd = project_dir,
        components = { "default" },
      }
    end

    return {
      {
        name = "Unreal: Build Editor",
        builder = build_definition,
        tags = { overseer.TAG.BUILD },
      },

      {
        name = "Unreal: Run Editor",
        builder = run_definition,
        tags = { overseer.TAG.RUN },
      },

      {
        name = "Unreal: Build + Run",
        builder = function()
          return {
            name = "Unreal: Build + Run",
            strategy = {
              "orchestrator",
              -- Sequential steps: each entry runs after the previous one succeeds.
              tasks = { build_definition(), run_definition() },
            },
            components = { "default" },
          }
        end,
      },

      {
        name = "Unreal: Generate Clang Database",
        builder = clang_database_definition,
      },
    }
  end,
}
