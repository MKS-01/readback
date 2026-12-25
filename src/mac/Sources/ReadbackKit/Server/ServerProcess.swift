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
