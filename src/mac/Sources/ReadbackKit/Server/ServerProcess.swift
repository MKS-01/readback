/// The line of a failed start that says why, rather than the shutdown chatter.
public func startupError(inLog log: String) -> String {
    let lines = log.split(separator: "\n")
    let cause = lines.last { $0.contains("ERROR") || $0.contains("Error:") || $0.contains("Errno") }
    return cause.map(String.init) ?? lines.suffix(2).joined(separator: "\n")
}

/// Finds readback servers in `ps -axo pid=,command=` output. The models live in
/// the server process, so ending it is what frees their memory.
public func serverPIDs(inProcessList list: String) -> [Int32] {
    let server = /(-m readback|\/bin\/readback)(\s|$)/
    return list.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: " ", maxSplits: 1)
        guard parts.count == 2, let pid = Int32(parts[0]), parts[1].contains(server),
              // A shell or editor that only mentions it is not a server.
              parts[1].prefix(while: { $0 != " " }).lowercased().contains("python")
        else { return nil }
        return pid
    }
}
