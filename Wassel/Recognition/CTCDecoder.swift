//
//  CTCDecoder.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//


import Foundation
import CoreML

nonisolated struct CTCDecoder {

    private static let negative = -Double.infinity

    private struct Beam {

        var blank: Double = -Double.infinity
        var nonBlank: Double = -Double.infinity

        var score: Double {
            CTCDecoder.logAdd(blank, nonBlank)
        }
    }

    // MARK: - Log Addition

    private static func logAdd(
        _ a: Double,
        _ b: Double
    ) -> Double {

        if a == negative { return b }
        if b == negative { return a }

        let maximum = max(a, b)

        return maximum + log1p(
            exp(min(a, b) - maximum)
        )
    }

    // MARK: - Beam Search

    static func decode(
        logits: MLMultiArray,
        beamWidth: Int = 10
    ) throws -> [Int] {

        let shape = logits.shape.map { $0.intValue }

        guard shape.count == 3,
              shape[0] > 0,
              shape[1] == 1,
              shape[2] == 684,
              beamWidth > 0 else {
            throw RecognitionError.invalidOutput
        }

        let timeSteps = shape[0]
        let classes = shape[2]

        let strides = logits.strides.map {
            $0.intValue
        }

        var beams: [[Int]: Beam] = [
            []: Beam(blank: 0, nonBlank: negative)
        ]

        for time in 0..<timeSteps {

            var values = [Double]()
            values.reserveCapacity(classes)

            for token in 0..<classes {

                let offset =
                    time * strides[0] +
                    token * strides[2]

                let value = logits[offset].doubleValue

                guard value.isFinite else {
                    throw RecognitionError.invalidOutput
                }

                values.append(value)
            }

            // Log Softmax

            let maximum = values.max()!

            let sum = values.reduce(0.0) {
                $0 + exp($1 - maximum)
            }

            let logSum = log(sum)

            let logProbs = values.map {
                $0 - maximum - logSum
            }

            var next: [[Int]: Beam] = [:]

            func update(
                _ prefix: [Int],
                blank: Double = -Double.infinity,
                nonBlank: Double = -Double.infinity
            ) {

                var beam = next[prefix] ?? Beam()

                beam.blank = logAdd(
                    beam.blank,
                    blank
                )

                beam.nonBlank = logAdd(
                    beam.nonBlank,
                    nonBlank
                )

                next[prefix] = beam
            }

            for (prefix, beam) in beams {

                let total = beam.score

                // Blank token

                update(
                    prefix,
                    blank: total + logProbs[0]
                )

                let last = prefix.last

                for token in 1..<classes {

                    let probability = logProbs[token]

                    if token == last {

                        update(
                            prefix,
                            nonBlank:
                                beam.nonBlank + probability
                        )

                        update(
                            prefix + [token],
                            nonBlank:
                                beam.blank + probability
                        )

                    } else {

                        update(
                            prefix + [token],
                            nonBlank:
                                total + probability
                        )
                    }
                }
            }

            let sorted = next.sorted {

                if $0.value.score == $1.value.score {
                    return $0.key.lexicographicallyPrecedes(
                        $1.key
                    )
                }

                return $0.value.score > $1.value.score
            }

            beams = Dictionary(
                uniqueKeysWithValues: sorted
                    .prefix(beamWidth)
                    .map { ($0.key, $0.value) }
            )
        }

        return beams.sorted {

            if $0.value.score == $1.value.score {
                return $0.key.lexicographicallyPrecedes(
                    $1.key
                )
            }

            return $0.value.score > $1.value.score

        }.first?.key ?? []
    }
}
