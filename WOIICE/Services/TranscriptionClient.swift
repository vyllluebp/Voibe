import Foundation

struct TranscriptionResponseParser {
    static func extractText(from data: Data, mode: ResponseMode, keyPath: String) throws -> String {
        switch mode {
        case .plainText:
            guard let string = String(data: data, encoding: .utf8) else {
                throw TranscriptionClient.TranscriptionError.parseError("Response is not UTF-8 text")
            }
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw TranscriptionClient.TranscriptionError.parseError("Response text was empty")
            }
            return trimmed

        case .jsonKeyPath:
            let json = try JSONSerialization.jsonObject(with: data)
            guard let value = extractValue(from: json, dottedPath: keyPath), !value.isEmpty else {
                throw TranscriptionClient.TranscriptionError.parseError("Could not find JSON key path '\(keyPath)'")
            }
            return value
        }
    }

    static func extractValue(from json: Any, dottedPath: String) -> String? {
        let components = dottedPath
            .split(separator: ".")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !components.isEmpty else { return nil }

        var current: Any = json
        for component in components {
            if let dict = current as? [String: Any], let next = dict[component] {
                current = next
            } else {
                return nil
            }
        }

        switch current {
        case let value as String:
            return value
        case let value as NSNumber:
            return value.stringValue
        default:
            return nil
        }
    }
}

final class TranscriptionClient {
    struct Response {
        let text: String
        let statusCode: Int
    }

    enum TranscriptionError: Error, LocalizedError {
        case invalidConfiguration(String)
        case invalidURL
        case network(Error)
        case httpStatus(Int, String)
        case parseError(String)

        var errorDescription: String? {
            switch self {
            case .invalidConfiguration(let message):
                return message
            case .invalidURL:
                return "Endpoint URL is invalid."
            case .network(let error):
                return "Network error: \(error.localizedDescription)"
            case .httpStatus(let code, let body):
                if body.isEmpty {
                    return "Server returned HTTP \(code)."
                }
                return "Server returned HTTP \(code): \(body)"
            case .parseError(let message):
                return "Response parse error: \(message)"
            }
        }
    }

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func transcribe(audioFileURL: URL, settings: AppSettings, secret: String?) async throws -> Response {
        guard let url = URL(string: settings.endpointURL) else {
            throw TranscriptionError.invalidURL
        }

        if let scheme = url.scheme?.lowercased(), scheme != "https" {
            let host = url.host?.lowercased()
            let localhost = host == "localhost" || host == "127.0.0.1"
            if !localhost {
                throw TranscriptionError.invalidConfiguration("Endpoint must use HTTPS.")
            }
        }

        let fileData = try Data(contentsOf: audioFileURL)
        let boundary = "Boundary-\(UUID().uuidString)"

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = max(5, settings.timeoutSec)
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        for header in settings.customHeaders {
            let key = header.key.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = header.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, !value.isEmpty else { continue }
            request.setValue(value, forHTTPHeaderField: key)
        }

        let secretHeader = settings.secretHeaderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let secret, !secret.isEmpty, !secretHeader.isEmpty {
            let prefix = settings.secretHeaderPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
            let combinedValue = prefix.isEmpty ? secret : "\(prefix) \(secret)"
            request.setValue(combinedValue, forHTTPHeaderField: secretHeader)
        }

        request.httpBody = makeMultipartBody(
            boundary: boundary,
            settings: settings,
            fileData: fileData,
            filename: audioFileURL.lastPathComponent
        )

        var lastError: Error?

        for attempt in 0...1 {
            do {
                let (data, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw TranscriptionError.network(URLError(.badServerResponse))
                }

                let statusCode = httpResponse.statusCode
                if statusCode >= 200 && statusCode < 300 {
                    let text = try TranscriptionResponseParser.extractText(
                        from: data,
                        mode: settings.responseMode,
                        keyPath: settings.responseJSONKeyPath
                    )
                    return Response(text: text, statusCode: statusCode)
                }

                let body = String(data: data, encoding: .utf8) ?? ""
                if statusCode >= 500 && attempt == 0 {
                    try await Task.sleep(for: .milliseconds(500))
                    continue
                }
                throw TranscriptionError.httpStatus(statusCode, body.trimmingCharacters(in: .whitespacesAndNewlines))
            } catch let error as URLError {
                if error.code == .timedOut && attempt == 0 {
                    try await Task.sleep(for: .milliseconds(500))
                    continue
                }
                lastError = TranscriptionError.network(error)
            } catch {
                lastError = error
            }
        }

        if let typed = lastError as? TranscriptionError {
            throw typed
        }
        throw TranscriptionError.network(lastError ?? URLError(.unknown))
    }

    private func makeMultipartBody(
        boundary: String,
        settings: AppSettings,
        fileData: Data,
        filename: String
    ) -> Data {
        var data = Data()

        for field in settings.extraMultipartFields {
            let key = field.key.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = field.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, !value.isEmpty else { continue }

            data.append("--\(boundary)\r\n")
            data.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n")
            data.append("\(value)\r\n")
        }

        let audioFieldName = settings.audioFieldName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "file"
            : settings.audioFieldName.trimmingCharacters(in: .whitespacesAndNewlines)

        data.append("--\(boundary)\r\n")
        data.append("Content-Disposition: form-data; name=\"\(audioFieldName)\"; filename=\"\(filename)\"\r\n")
        data.append("Content-Type: audio/wav\r\n\r\n")
        data.append(fileData)
        data.append("\r\n")

        data.append("--\(boundary)--\r\n")
        return data
    }
}

private extension Data {
    mutating func append(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}
