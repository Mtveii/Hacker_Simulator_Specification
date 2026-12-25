class_name ShellProfile
extends RefCounted

var id: String = "linux"
var name: String = "Linux Bash"
var prompt_local: String = "player@workstation:~$"
var prompt_remote: String = "deploy@staging:~$"
var case_sensitive: bool = true
var remote_profile: String = "linux_bash"

func _init(p_id: String = "linux", p_name: String = "Linux Bash", p_prompt_local: String = "player@workstation:~$", p_prompt_remote: String = "deploy@staging:~$", p_case_sensitive: bool = true, p_remote_profile: String = "linux_bash") -> void:
	id = p_id
	name = p_name
	prompt_local = p_prompt_local
	prompt_remote = p_prompt_remote
	case_sensitive = p_case_sensitive
	remote_profile = p_remote_profile

static var PROFILES: Dictionary = {
	"linux": ShellProfile.new("linux", "Linux Bash", "player@workstation:~$", "deploy@staging:~$", true, "linux_bash"),
	"windows": ShellProfile.new("windows", "Windows PowerShell", "PS C:\\Users\\player>", "PS C:\\Users\\player>", false, "windows_powershell"),
	"macos": ShellProfile.new("macos", "macOS zsh", "player@MacBook ~ %", "deploy@staging:~%", true, "linux_bash"),
}

static func get_profile(profile_id: String) -> ShellProfile:
	return PROFILES.get(profile_id, PROFILES["linux"])

static func get_ids() -> Array:
	return PROFILES.keys()

static func get_prompt(profile_id: String, is_remote: bool = false) -> String:
	var profile: ShellProfile = get_profile(profile_id)
	if is_remote:
		return profile.prompt_remote
	return profile.prompt_local
