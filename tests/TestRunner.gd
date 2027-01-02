extends SceneTree

const TEST_SCRIPTS: Array[String] = [
	"res://tests/unit/TokenizerTest.gd",
	"res://tests/unit/MatcherTest.gd",
	"res://tests/unit/MissionRuntimeTest.gd",
	"res://tests/unit/QAChecklistTest.gd",
	"res://tests/unit/SaveServiceTest.gd",
	"res://tests/unit/SecurityTest.gd",
	"res://tests/unit/AuditRegressionTest.gd",
	"res://tests/integration/DesktopSmokeTest.gd",
	"res://tests/integration/CampaignFlowTest.gd",
	"res://tests/integration/FullAspectTest.gd",
	"res://tests/unit/PseudoCommandTest.gd",
	"res://tests/integration/VisualConsoleTest.gd",
	"res://tests/unit/CommandCoverageTest.gd",
	"res://tests/integration/BrowserChromeTest.gd",
	"res://tests/unit/AssetReferenceTest.gd",
	"res://tests/unit/CommandCatalogTest.gd",
	"res://tests/unit/OsVisualProfileTest.gd",
	"res://tests/integration/OsSpecificAuditTest.gd",
	"res://tests/integration/TaskbarControlsTest.gd",
	"res://tests/unit/TaskbarSwitchTest.gd",
	"res://tests/integration/OsFidelityTest.gd",
	"res://tests/integration/IconLayoutTest.gd",
	"res://tests/integration/DockMagnifyTest.gd",
	"res://tests/integration/ButtonAlignmentTest.gd",
	"res://tests/integration/IconPolishTest.gd",
	"res://tests/integration/DesignAuditTest.gd",
	"res://tests/unit/BootVisualRestoreTest.gd",
	"res://tests/integration/WindowVisualStateTest.gd",
	"res://tests/unit/RuntimeErrorRegressionTest.gd",
	"res://tests/integration/UiScaleTest.gd",
	"res://tests/integration/InteractiveControlsTest.gd",
	"res://tests/unit/TokenizerWhitespaceTest.gd",
	"res://tests/integration/ContentSafetyTest.gd",
	"res://tests/integration/TerminalOsErrorTest.gd",
	"res://tests/integration/ProfileIconRefreshTest.gd",
	"res://tests/integration/TerminalProfileColorsTest.gd",
	"res://tests/integration/LinuxLightWindowTest.gd",
	"res://tests/integration/WindowErgonomicsTest.gd",
	"res://tests/integration/DesktopPolishTest.gd",
	"res://tests/integration/LayoutPolishTest.gd",
]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var total_passed: int = 0
	var total_failed: int = 0
	for path in TEST_SCRIPTS:
		if not ResourceLoader.exists(path):
			continue
		var script: GDScript = load(path)
		if script == null:
			print("LOAD FAIL: %s" % [path])
			total_failed += 1
			continue
		var node: Node = script.new()
		if node == null:
			print("INSTANTIATE FAIL: %s" % [path])
			total_failed += 1
			continue
		root.add_child(node)
		if node.has_method("is_test_finished"):
			var frames: int = 0
			while not node.call("is_test_finished") and frames < 120:
				await process_frame
				frames += 1
		total_passed += int(node.get("passed"))
		total_failed += int(node.get("failed"))
		root.remove_child(node)
		node.free()
	print("ALL TESTS: %d passed, %d failed" % [total_passed, total_failed])
	quit(1 if total_failed > 0 else 0)
