import Foundation

/// Checks the reviewed rain, rhythm and rest events in a U4 candidate.
enum P56RainReview {
    enum Event: String, Decodable {
        case rainHeard, breathPaced, finalDrop, childStopsCounting
        case waitingForDrop, rainStillHeard, resting, eyesClosed
    }

    struct Evidence: Decodable {
        let pageNumber: Int
        let sourceSHA256UTF8: String
        let quote: String
        let events: [Event]
    }

    enum Failure: Error, Equatable {
        case pageOrder
        case source(Int)
        case transition(Int, Event)
        case incomplete
    }

    private enum Phase { case opening, listening, pacing, released, resting, closed }
    private enum Rain { case unknown, falling, stopped }

    static func validate(pages: [String], evidence: [Evidence]) throws {
        let numbers = evidence.map(\.pageNumber)
        guard pages.count == 8, numbers == numbers.sorted(),
              Set(numbers).count == numbers.count, numbers.allSatisfy((1...8).contains) else {
            throw Failure.pageOrder
        }

        var phase = Phase.opening
        var rain = Rain.unknown
        for entry in evidence {
            let text = pages[entry.pageNumber - 1]
            guard P56Digest.sha256(Data(text.utf8)) == entry.sourceSHA256UTF8,
                  !entry.quote.isEmpty, text.contains(entry.quote), !entry.events.isEmpty else {
                throw Failure.source(entry.pageNumber)
            }
            for event in entry.events {
                let failure = Failure.transition(entry.pageNumber, event)
                switch event {
                case .rainHeard:
                    guard phase == .opening else { throw failure }
                    rain = .falling
                    phase = .listening
                case .breathPaced:
                    guard phase == .listening, rain == .falling else { throw failure }
                    phase = .pacing
                case .finalDrop:
                    guard phase == .pacing, rain == .falling else { throw failure }
                    rain = .stopped
                case .childStopsCounting:
                    guard phase == .pacing else { throw failure }
                    phase = .released
                case .waitingForDrop:
                    guard rain == .falling, phase == .listening || phase == .pacing else { throw failure }
                case .rainStillHeard:
                    guard rain == .falling, phase == .released || phase == .resting else { throw failure }
                case .resting:
                    guard phase == .released else { throw failure }
                    phase = .resting
                case .eyesClosed:
                    guard phase == .resting else { throw failure }
                    phase = .closed
                }
            }
        }
        guard phase == .closed else { throw Failure.incomplete }
    }
}
