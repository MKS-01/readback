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
