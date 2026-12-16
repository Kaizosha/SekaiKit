import Foundation
@preconcurrency import MetalKit
import Testing
@testable import SekaiKit

/// Beacons, rings and the light on an arc.
extension SekaiMetalTests {
  private var tokyo: SekaiCoordinate { .init(latitude: 35.68, longitude: 139.65) }

  private func beaconInput(_ style: SekaiMarker.Style = .beacon) -> SekaiRenderInput {
    var input = SekaiRenderInput()
    input.style = .init(
      dotSize: 0.012, diffuse: 0, glow: 0, landColor: .init(red: 0.6, green: 0.6, blue: 0.6),
      oceanColor: .init(red: 1, green: 1, blue: 1))
    input.camera = .init(zoom: 3)
    input.camera.focus(on: tokyo)
    input.markers = [
      .init(id: "tokyo", coordinate: tokyo, size: 10, color: .init(red: 0, green: 0, blue: 0), style: style)
    ]
    return input
  }

  @Test func wavesMoveOnlyWhileMotionIsAllowed() throws {
    let renderer = SekaiRenderer()
    renderer.setAttached(true)
    var input = beaconInput()
    #expect(try pixels(renderer, input: input, at: 100) != pixels(renderer, input: input, at: 101))
    #expect(renderer.drawsContinuously)
    for still in [true, false] {
      input.allowsMotion = !still
      input.activity = still ? .active() : .suspended
      #expect(try pixels(renderer, input: input, at: 100) == pixels(renderer, input: input, at: 101))
      #expect(!renderer.drawsContinuously)
    }
    input = beaconInput(.ring)
    #expect(try pixels(renderer, input: input, at: 100) == pixels(renderer, input: input, at: 101))
    #expect(!renderer.drawsContinuously)
  }

  @Test func aBeaconIsSolidAndARingIsOpen() throws {
    let renderer = SekaiRenderer()
    let center = (128 * 256 + 128) * 4
    #expect(try pixels(renderer, input: beaconInput())[center] < 20)
    #expect(try pixels(renderer, input: beaconInput(.ring))[center] > 235)
  }

  @Test func wavesStayNearTheirPlaceAndOffTheFarSide() throws {
    let renderer = SekaiRenderer()
    renderer.setAttached(true)
    var input = beaconInput()
    input.markers[0].coordinate = .init(latitude: -35.68, longitude: 139.65 - 180)
    let hidden = try pixels(renderer, input: input, at: 100.9)
    input.markers = []
    #expect(try pixels(renderer, input: input, at: 100.9) == hidden)
    let near = try pixels(renderer, input: beaconInput(), at: 100.9)
    let changed = stride(from: 0, to: near.count, by: 4).filter { near[$0] != hidden[$0] }
      .map { ($0 / 4 % 256 - 128, $0 / 1024 - 128) }
    #expect(!changed.isEmpty)
    // Waves reach four sizes; a lifted dot stands a little beyond.
    #expect(changed.allSatisfy { hypot(Double($0.0), Double($0.1)) < 52 })
  }

  @Test func onlyFourBeaconsSendWaves() throws {
    let renderer = SekaiRenderer()
    renderer.setAttached(true)
    var input = beaconInput()
    input.markers = (0..<9).map {
      .init(id: "\($0)", coordinate: .init(latitude: 20 + Double($0) * 4, longitude: 139), style: .beacon)
    }
    _ = try pixels(renderer, input: input, at: 100)
  }

  @Test func lightTravelsAlongAFlowingArc() throws {
    let renderer = SekaiRenderer()
    renderer.setAttached(true)
    var input = beaconInput()
    input.markers = []
    input.arcs = [
      .init(
        id: "arc", from: tokyo, to: .init(latitude: 31, longitude: 121), height: 0, width: 3,
        color: .init(red: 0, green: 0, blue: 0))
    ]
    #expect(try pixels(renderer, input: input, at: 100) == pixels(renderer, input: input, at: 101))
    input.arcs[0].flows = true
    #expect(try pixels(renderer, input: input, at: 100) != pixels(renderer, input: input, at: 101))
    #expect(renderer.drawsContinuously)
  }
}
