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
        request(url) { [weak self] result in
            self?.decode(result, as: [NFTCollection].self, completion)
        }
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

    func fetchProfile(completion: @escaping (Result<UserProfile, Error>) -> Void) {
        let url = APIConfig.baseURL
            .appendingPathComponent("profile")
            .appendingPathComponent("1")
        request(url) { [weak self] result in
            self?.decode(result, as: UserProfile.self, completion)
        }
    }

    func updateProfile(_ update: ProfileUpdate, completion: @escaping (Result<UserProfile, Error>) -> Void) {
        let fallback = UserProfile(
            name: update.name,
            description: update.description,
            website: update.website,
            likes: update.likes
        )
        send(update, url: profileURL, fallback: fallback, completion: completion)
    }

    func fetchOrder(completion: @escaping (Result<NFTOrder, Error>) -> Void) {
        request(orderURL) { [weak self] result in
            self?.decode(result, as: NFTOrder.self, completion)
        }
    }

    func updateOrder(_ update: OrderUpdate, completion: @escaping (Result<NFTOrder, Error>) -> Void) {
        send(update, url: orderURL, fallback: NFTOrder(nfts: update.nfts), completion: completion)
    }

    private var profileURL: URL {
        APIConfig.baseURL.appendingPathComponent("profile").appendingPathComponent("1")
    }

    private var orderURL: URL {
        APIConfig.baseURL.appendingPathComponent("orders").appendingPathComponent("1")
    }

    private func fetchNFT(id: String, completion: @escaping (Result<NFT, Error>) -> Void) {
        let url = APIConfig.baseURL
            .appendingPathComponent("nft")
            .appendingPathComponent(id)
        request(url) { [weak self] result in
            self?.decode(result, as: NFT.self, completion)
        }
    }

    private func send<Body: Encodable, Response: Decodable>(
        _ body: Body,
        url: URL,
        fallback: Response,
        completion: @escaping (Result<Response, Error>) -> Void
    ) {
        let data: Data
        do {
            data = try JSONEncoder().encode(body)
        } catch {
            finish(.failure(error), completion)
            return
        }
        request(url, method: "PUT", body: data, allowsEmpty: true) { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let error):
                self.finish(.failure(error), completion)
            case .success(let data) where data.isEmpty:
                self.finish(.success(fallback), completion)
            case .success(let data):
                self.decoderQueue.async { [weak self] in
                    guard let self else { return }
                    if let decoded = try? JSONDecoder().decode(Response.self, from: data) {
                        self.finish(.success(decoded), completion)
                    } else {
                        self.finish(.success(fallback), completion)
                    }
                }
            }
        }
    }

    private func decode<T: Decodable>(
        _ result: Result<Data, Error>,
        as type: T.Type,
        _ completion: @escaping (Result<T, Error>) -> Void
    ) {
        switch result {
        case .failure(let error):
            finish(.failure(error), completion)
        case .success(let data):
            decoderQueue.async { [weak self] in
                guard let self else { return }
                do {
                    let value = try JSONDecoder().decode(type, from: data)
                    self.finish(.success(value), completion)
                } catch {
                    self.finish(.failure(error), completion)
                }
            }
        }
    }

    private func request(
        _ url: URL,
        method: String = "GET",
        body: Data? = nil,
        allowsEmpty: Bool = false,
        completion: @escaping (Result<Data, Error>) -> Void
    ) {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }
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
            let payload = data ?? Data()
            if payload.isEmpty && !allowsEmpty {
                completion(.failure(NetworkError.emptyData))
                return
            }
            completion(.success(payload))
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
