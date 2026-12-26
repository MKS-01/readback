import Testing
@testable import ReadbackKit

@Test func findsServersButNotTheCLIOrAMention() {
    let list = """
      101 /repo/.venv/bin/python3 -m readback --host 127.0.0.1 --port 8000
      102 /opt/Python.app/Contents/MacOS/Python /repo/.venv/bin/readback
      103 /Users/x/.local/bin/readback-cli
      104 /bin/zsh -c python -m readback
      105 /repo/.venv/bin/python3 -m readback_tools
    """
    #expect(serverPIDs(inProcessList: list) == [101, 102])
}

@Test func picksTheLineThatSaysWhyAStartFailed() {
    let log = "INFO: up\nERROR: [Errno 48] address already in use\nINFO: Waiting\nINFO: shutdown complete."
    #expect(startupError(inLog: log) == "ERROR: [Errno 48] address already in use")
    #expect(startupError(inLog: "one\ntwo\nthree") == "two\nthree")
}
