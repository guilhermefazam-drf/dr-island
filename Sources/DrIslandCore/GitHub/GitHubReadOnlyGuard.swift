import Foundation

/// GitHub is read-only for this app, like Jira. Every `gh` call goes through `GitHubClient.run`, which asks this guard
/// first, and refuses anything that could change something on GitHub:
///
/// - only `gh api …` runs (no `gh pr merge`, `gh repo delete`, `gh issue create`…);
/// - the flags are an allowlist: an unknown flag, a bundle of short flags (`-iX…`), a second endpoint or `--` is
///   refused, so `gh` can never read the arguments differently from this guard;
/// - a REST call must be a `GET`/`HEAD`: an explicit other method, a body (`--input`) or form fields without
///   `--method GET` (`gh` turns those into a `POST`) are refused, in every spelling (`-f k=v`, `-fk=v`, `--field=k=v`);
/// - method-override headers (`X-HTTP-Method-Override` and the like) are refused;
/// - the GraphQL endpoint takes `POST` for reads too, so there the query must be a plain `query`, with no `mutation`
///   and no `subscription`.
///
/// The one exception is the sync of the app's own settings/history file to a secret gist (`GistSyncClient`): it may
/// `POST` to `gists` and `PATCH` `gists/<id>`, and only when the caller says so with `allowGistWrite`. Pull requests,
/// repositories, issues and everything else stay untouchable.
public enum GitHubReadOnlyGuard {
    /// Throws `GitHubError.notReadOnly` when `arguments` could write.
    public static func validate(_ arguments: [String], allowGistWrite: Bool = false) throws {
        guard arguments.first == "api", arguments.count >= 2 else { throw GitHubError.notReadOnly("só `gh api` é permitido") }
        let parsed = try parse(Array(arguments.dropFirst()))
        let endpoint = parsed.endpoint.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        if let header = parsed.headers.first(where: isMethodOverride) {
            throw GitHubError.notReadOnly("cabeçalho \(header)")
        }

        if endpoint == "graphql" {
            guard parsed.method == nil || parsed.method == "POST" else { throw GitHubError.notReadOnly("método \(parsed.method ?? "")") }
            guard !parsed.hasInput else { throw GitHubError.notReadOnly("--input no GraphQL") }
            try validateQuery(parsed.fields["query"])
            return
        }

        let method = parsed.method ?? ((parsed.hasInput || !parsed.fields.isEmpty) ? "POST" : "GET")
        // With `--method GET` the fields become query parameters, so they are reads too; a body never is.
        if (method == "GET" || method == "HEAD"), !parsed.hasInput { return }
        if allowGistWrite, isOwnGistWrite(method: method, endpoint: endpoint) { return }
        throw GitHubError.notReadOnly("\(method) \(endpoint)")
    }

    // MARK: Parsing

    private struct Parsed {
        var endpoint = ""
        var method: String?
        var hasInput = false
        var fields: [String: String] = [:]
        var headers: [String] = []
    }

    /// `gh api` flags that take a value, by long name, and their one-letter forms.
    private static let valueFlags: Set<String> = [
        "method", "input", "field", "raw-field", "header", "jq", "template", "hostname", "cache", "preview",
    ]
    private static let shortValueFlags: [Character: String] = [
        "X": "method", "F": "field", "f": "raw-field", "H": "header", "q": "jq", "t": "template", "p": "preview",
    ]
    /// `gh api` flags without a value: they change only how the answer is read or printed.
    private static let boolFlags: Set<String> = ["paginate", "slurp", "silent", "include", "verbose"]
    private static let shortBoolFlags: [Character: String] = ["i": "include"]

    private static func parse(_ args: [String]) throws -> Parsed {
        var parsed = Parsed()
        var index = 0
        func value(for name: String) throws -> String {
            index += 1
            guard index < args.count else { throw GitHubError.notReadOnly("--\(name) sem valor") }
            return args[index]
        }
        while index < args.count {
            let arg = args[index]
            if arg == "-" || !arg.hasPrefix("-") {
                guard parsed.endpoint.isEmpty else { throw GitHubError.notReadOnly("argumento a mais: \(arg)") }
                parsed.endpoint = arg
            } else if arg.hasPrefix("--") {
                let body = arg.dropFirst(2)
                guard !body.isEmpty else { throw GitHubError.notReadOnly("`--` não é permitido") }
                let parts = body.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                let name = String(parts[0])
                if valueFlags.contains(name) {
                    try apply(name, parts.count > 1 ? String(parts[1]) : try value(for: name), to: &parsed)
                } else if boolFlags.contains(name), parts.count == 1 {
                    // A harmless flag such as --paginate or --silent.
                } else {
                    throw GitHubError.notReadOnly("opção desconhecida: --\(name)")
                }
            } else {
                // One short flag, with its value either attached (`-XPOST`, `-fk=v`) or next. Bundles such as
                // `-iXDELETE` are refused rather than parsed.
                let letter = arg[arg.index(after: arg.startIndex)]
                let rest = String(arg.dropFirst(2))
                if let name = shortValueFlags[letter] {
                    try apply(name, rest.isEmpty ? try value(for: name) : rest, to: &parsed)
                } else if shortBoolFlags[letter] != nil, rest.isEmpty {
                    // -i
                } else {
                    throw GitHubError.notReadOnly("opção desconhecida: \(arg)")
                }
            }
            index += 1
        }
        guard !parsed.endpoint.isEmpty else { throw GitHubError.notReadOnly("sem endpoint") }
        return parsed
    }

    private static func apply(_ name: String, _ value: String, to parsed: inout Parsed) throws {
        switch name {
        case "method":
            parsed.method = value.uppercased()
        case "input":
            parsed.hasInput = true
        case "field", "raw-field":
            let parts = value.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            parsed.fields[String(parts[0])] = parts.count > 1 ? String(parts[1]) : ""
        case "header":
            parsed.headers.append(value)
        default:
            break  // --jq, --template, --hostname, --cache, --preview: they do not change the request's verb or body
        }
    }

    /// Headers some servers read as "treat this request as another method".
    private static func isMethodOverride(_ header: String) -> Bool {
        let name = header.split(separator: ":", maxSplits: 1).first.map { $0.trimmingCharacters(in: .whitespaces).lowercased() } ?? ""
        return ["x-http-method-override", "x-http-method", "x-method-override"].contains(name)
    }

    // MARK: GraphQL

    /// A GraphQL document is read-only when it is a `query` (or the anonymous `{ … }` shorthand) and nowhere says
    /// `mutation` or `subscription`.
    static func validateQuery(_ query: String?) throws {
        guard let query, !query.isEmpty else { throw GitHubError.notReadOnly("GraphQL sem query") }
        let lowered = query.lowercased()
        for word in ["mutation", "subscription"] where containsWord(word, in: lowered) {
            throw GitHubError.notReadOnly("GraphQL \(word)")
        }
        let first = lowered.drop { $0.isWhitespace }
        guard first.hasPrefix("query") || first.hasPrefix("{") || first.hasPrefix("fragment") else {
            throw GitHubError.notReadOnly("GraphQL que não é uma query")
        }
    }

    private static func containsWord(_ word: String, in text: String) -> Bool {
        var search = text.startIndex..<text.endIndex
        while let range = text.range(of: word, range: search) {
            let before = range.lowerBound == text.startIndex ? nil : text[text.index(before: range.lowerBound)]
            let after = range.upperBound == text.endIndex ? nil : text[range.upperBound]
            let isWord =
                (before.map { !($0.isLetter || $0.isNumber || $0 == "_") } ?? true)
                && (after.map { !($0.isLetter || $0.isNumber || $0 == "_") } ?? true)
            if isWord { return true }
            search = range.upperBound..<text.endIndex
        }
        return false
    }

    // MARK: Gist exception

    /// `POST gists` (create) and `PATCH gists/<id>` (update): the app's own backup gist, nothing else.
    private static func isOwnGistWrite(method: String, endpoint: String) -> Bool {
        let parts = endpoint.split(separator: "/").map(String.init)
        guard parts.first == "gists" else { return false }
        switch (method, parts.count) {
        case ("POST", 1): return true
        case ("PATCH", 2): return parts[1].allSatisfy { $0.isLetter || $0.isNumber }
        default: return false
        }
    }
}
