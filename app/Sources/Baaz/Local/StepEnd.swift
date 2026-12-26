// How a local step, or all of them, came out.

import Foundation

enum StepEnd: Equatable {
    case done(String)
    /// It was tried and did not work, or must not be done; the words say which.
    case failed(String)
    /// The user said no, or nothing.
    case declined(String)
    /// Nothing was done, because it is not clear how: the model should look at the screen.
    case unsure
}

/// What a request came to when the rules carried it out.
enum LocalEnd: Equatable {
    case done(String), failed(String), declined(String)
    /// What is left of the request, for the model.
    case handOver(String)
}

/// Whether something changed on the screen after a step.
enum Evidence { case changed, same, unknown }
