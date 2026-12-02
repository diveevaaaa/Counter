import Foundation

enum NetworkError: Error {
    case invalidResponse
    case httpStatus(Int)
    case emptyData
}

final class NetworkClient {
    private let session: URLSession
    private let decoderQueue = DispatchQueue(label: "ru.practicum.FakeNFT.decoder", qos: .userInitiated)

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchCollections(completion: @escaping (Result<[NFTCollection], Error>) -> Void) {
        let url = APIConfig.baseURL.appendingPathComponent("collections")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !APIConfig.token.isEmpty {
            request.setValue(APIConfig.token, forHTTPHeaderField: "X-Practicum-Mobile-Token")
        }

        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            if let error {
                self.finish(.failure(error), completion)
                return
            }
            guard let http = response as? HTTPURLResponse else {
                self.finish(.failure(NetworkError.invalidResponse), completion)
                return
            }
            guard (200...299).contains(http.statusCode) else {
                self.finish(.failure(NetworkError.httpStatus(http.statusCode)), completion)
                return
            }
            guard let data, !data.isEmpty else {
                self.finish(.failure(NetworkError.emptyData), completion)
                return
            }
            self.decoderQueue.async { [weak self] in
                guard let self else { return }
                do {
                    let collections = try JSONDecoder().decode([NFTCollection].self, from: data)
                    self.finish(.success(collections), completion)
                } catch {
                    self.finish(.failure(error), completion)
                }
            }
        }.resume()
    }

    func fetchNFTs(ids: [String], completion: @escaping (Result<[NFT], Error>) -> Void) {
        guard !ids.isEmpty else {
            finish(.success([]), completion)
            return
        }
        let group = DispatchGroup()
        let joinQueue = DispatchQueue(label: "ru.practicum.FakeNFT.nft-join")
        var byID: [String: NFT] = [:]
        var failure: Error?
        for id in ids {
            group.enter()
            fetchNFT(id: id) { result in
                joinQueue.async {
                    switch result {
                    case .success(let nft):
                        byID[id] = nft
                    case .failure(let error):
                        if failure == nil {
                            failure = error
                        }
                    }
                    group.leave()
                }
            }
        }
        group.notify(queue: .main) {
            if let failure {
                completion(.failure(failure))
                return
            }
            completion(.success(ids.compactMap { byID[$0] }))
        }
    }

    func fetchUser(id: String, completion: @escaping (Result<NFTUser, Error>) -> Void) {
        let url = APIConfig.baseURL
            .appendingPathComponent("users")
            .appendingPathComponent(id)
        request(url) { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let error):
                self.finish(.failure(error), completion)
            case .success(let data):
                self.decoderQueue.async { [weak self] in
                    guard let self else { return }
                    do {
                        let user = try JSONDecoder().decode(NFTUser.self, from: data)
                        self.finish(.success(user), completion)
                    } catch {
                        self.finish(.failure(error), completion)
                    }
                }
            }
        }
    }

    private func fetchNFT(id: String, completion: @escaping (Result<NFT, Error>) -> Void) {
        let url = APIConfig.baseURL
            .appendingPathComponent("nft")
            .appendingPathComponent(id)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !APIConfig.token.isEmpty {
            request.setValue(APIConfig.token, forHTTPHeaderField: "X-Practicum-Mobile-Token")
        }
        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            if let error {
                self.finish(.failure(error), completion)
                return
            }
            guard let http = response as? HTTPURLResponse else {
                self.finish(.failure(NetworkError.invalidResponse), completion)
                return
            }
            guard (200...299).contains(http.statusCode) else {
                self.finish(.failure(NetworkError.httpStatus(http.statusCode)), completion)
                return
            }
            guard let data, !data.isEmpty else {
                self.finish(.failure(NetworkError.emptyData), completion)
                return
            }
            self.decoderQueue.async { [weak self] in
                guard let self else { return }
                do {
                    let nft = try JSONDecoder().decode(NFT.self, from: data)
                    self.finish(.success(nft), completion)
                } catch {
                    self.finish(.failure(error), completion)
                }
            }
        }.resume()
    }

    private func request(_ url: URL, completion: @escaping (Result<Data, Error>) -> Void) {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !APIConfig.token.isEmpty {
            request.setValue(APIConfig.token, forHTTPHeaderField: "X-Practicum-Mobile-Token")
        }
        session.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(.failure(NetworkError.invalidResponse))
                return
            }
            guard (200...299).contains(http.statusCode) else {
                completion(.failure(NetworkError.httpStatus(http.statusCode)))
                return
            }
            guard let data, !data.isEmpty else {
                completion(.failure(NetworkError.emptyData))
                return
            }
            completion(.success(data))
        }.resume()
    }

    private func finish<T>(
        _ result: Result<T, Error>,
        _ completion: @escaping (Result<T, Error>) -> Void
    ) {
        DispatchQueue.main.async {
            completion(result)
        }
    }
}
