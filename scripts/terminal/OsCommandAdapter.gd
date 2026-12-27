class_name OsCommandAdapter
extends RefCounted

static func handle(cmd: String, args: Array, os_id: String, base_handler: TerminalPseudoCommand) -> Dictionary:
	var low: String = cmd.to_lower()
	match os_id:
		"windows":
			var w: Dictionary = _windows(low, args, base_handler)
			if not w.is_empty():
				return w
		"macos":
			var m: Dictionary = _macos(low, args, base_handler)
			if not m.is_empty():
				return m
	return {}

static func _ok(stdout: String) -> Dictionary:
	return {"handled": true, "stdout": stdout, "stderr": "", "exit_code": 0}

static func _err(stderr: String) -> Dictionary:
	return {"handled": true, "stdout": "", "stderr": stderr, "exit_code": 1}

static func _windows(cmd: String, args: Array, base: TerminalPseudoCommand) -> Dictionary:
	match cmd:
		"ipconfig":
			return _ok("Windows IP Configuration\n\nEthernet adapter Ethernet:\n   Connection-specific DNS Suffix  . : northstar.local\n   IPv4 Address. . . . . . . . . . . : 192.168.1.42\n   Subnet Mask . . . . . . . . . . . : 255.255.255.0\n   Default Gateway . . . . . . . . . : 192.168.1.1\n")
		"get-location", "pwd", "cd":
			if args.is_empty() and cmd != "get-location":
				return _ok("")
			return _ok("Path\n----\nC:\\Users\\player\n")
		"get-childitem", "ls", "dir":
			return _ok("    Directory: C:\\Users\\player\n\nMode                 LastWriteTime         Length Name\n----                 -------------         ------ ----\nd-----          25.12.2026     10:00                projects\n-a----          25.12.2026     10:00            128 .bashrc\n")
		"set-location", "chdir":
			return _ok("")
		"type", "get-content", "cat":
			return base.handle("cat", "windows")
		"get-process", "tasklist":
			return _ok("Image Name                     PID Session Name        Mem Usage\n========================= ======== ================ ============\nbash.exe                      102 Console               4,204 K\ndesktop-shell.exe             418 Console              18,912 K\nterminal.exe                  522 Console              12,640 K\n")
		"get-service", "sc":
			return _ok("Status   Name               DisplayName\n------   ----               -----------\nRunning  demo-app           demo-app service\nRunning  sshd               OpenSSH SSH Server\n")
		"systeminfo":
			return _ok("Host Name:                 WORKSTATION\nOS Name:                   Microsoft Windows 11 Pro\nOS Version:                10.0.22631 N/A Build 22631\nSystem Type:               x64-based PC\nTotal Physical Memory:     16,384 MB\n")
		"netstat":
			return _ok("Active Connections\n\n  Proto  Local Address          Foreign Address        State\n  TCP    0.0.0.0:22            WORKSTATION:0          LISTENING\n  TCP    0.0.0.0:8080          WORKSTATION:0          LISTENING\n")
		"tracert":
			return _ok("Tracing route to staging.lab [10.0.1.42]\nover a maximum of 30 hops:\n  1     1 ms    <1 ms    <1 ms  192.168.1.1\n  2     2 ms     1 ms     2 ms  staging.lab [10.0.1.42]\nTrace complete.\n")
		"get-command":
			return _ok("CommandType     Name                                               Version    Source\n-----------     ----                                               -------    ------\nCmdlet          Get-ChildItem                                      7.4.0      Microsoft.PowerShell.Management\n")
		"get-help":
			return _ok("NAME\n    Get-Command\nSYNOPSIS\n    Gets all commands.\n")
		"write-output", "write-host":
			return _ok(" ".join(args) + "\n")
		"get-history":
			return _ok("  Id CommandLine\n  -- -----------\n   1 Get-Location\n")
		"cls":
			return _ok("__CLEAR__\n")
		"test-netconnection":
			return _ok("ComputerName     : staging.lab\nRemoteAddress    : 10.0.1.42\nTcpTestSucceeded : True\n")
		"resolve-dnsname":
			return _ok("Name                                           Type   IPAddress\n----                                           ----   ---------\nstaging.lab                                    A      10.0.1.42\n")
		"get-netipaddress":
			return _ok("InterfaceAlias : Ethernet\nIPAddress      : 192.168.1.42\nPrefixLength   : 24\n")
		_:
			return {}

static func _macos(cmd: String, args: Array, base: TerminalPseudoCommand) -> Dictionary:
	match cmd:
		"sw_vers":
			return _ok("ProductName:\tmacOS\nProductVersion:\t14.5\nBuildVersion:\t23F79\n")
		"diskutil":
			if "list" in args:
				return _ok("Device:\t/dev/disk0 (internal, physical):\n   #:                       TYPE NAME                    SIZE       IDENTIFIER\n   0:      GUID_partition_scheme                        *53.7 GB    disk0\n   1:                        EFI EFI                     209.7 MB   disk0s1\n   2:                  Apple_HFS Macintosh HD            53.2 GB    disk0s2\n")
			return _ok("Disk /dev/disk0: 53.7 GB\n")
		"launchctl":
			if "list" in args:
				return _ok("PID\tStatus\tLabel\n522\t0\tdemo-app\n")
			return _ok("launchctl: service loaded\n")
		"ifconfig":
			return _ok("lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384\n\tinet 127.0.0.1 netmask 0xff000000\nen0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500\n\tinet 192.168.1.42 netmask 0xffffff00 broadcast 192.168.1.255\n")
		"pmset":
			return _ok("Software Sleep Delay: 15 minutes\nDisplays Sleep Delay: 5 minutes\n")
		"system_profiler":
			return _ok("Hardware:\n    Model Name: MacBook Pro\n    Model Identifier: MacBookPro15,2\n    Processor Name: Intel Core i7\n    Total Number of Cores: 8\n    Memory: 16 GB\n")
		"vm_stat":
			return _ok("Mach Virtual Memory Statistics:\nPages free:                              2604800.\nPages active:                              812400.\n")
		"mdfind":
			return _ok("/home/player/projects/demo-app/README.md\n")
		"pbcopy", "pbpaste":
			return _ok("")
		"open":
			return _ok("")
		"osascript":
			return _ok("")
		"brew":
			return _ok("==> Homebrew 4.3.0\n==> Installed formulae: git, node, python3\n")
		"xf":
			return _ok("")
		"security":
			return _ok("SecKeychainSearchCopyNext: keychain \"login\"\n")
		"csrutil":
			return _ok("System Integrity Protection status: enabled.\n")
		"spctl":
			return _ok("assessments: enabled\n")
		"fdesetup":
			return _ok("FileVault is On.\n")
		"profiles":
			return _ok("There are no configuration profiles installed\n")
		"uname":
			return _ok("Darwin\n" if args.is_empty() else _ok("Darwin Kernel Version 23.6.0\n")["stdout"])
		_:
			return {}
