import Foundation
import Testing
@testable import CatCutCore

@Test func undoRestoresPrevious() {
    var history = EditHistory()
    let before = projectWithClips(2)
    var after = before
    after.deleteClips([after.mainTrack[0].id])
    history.record(before: before, label: "Eliminar")
    #expect(history.undo(current: after) == before)
}

@Test func redoReappliesChange() {
    var history = EditHistory()
    let before = projectWithClips(2)
    var after = before
    after.split(at: sec(1))
    history.record(before: before, label: "Dividir")
    let undone = history.undo(current: after)!
    #expect(history.canRedo)
    #expect(history.redo(current: undone) == after)
    #expect(!history.canRedo)
}

@Test func newEditClearsRedo() {
    var history = EditHistory()
    let a = projectWithClips(1)
    var b = a
    b.split(at: sec(1))
    history.record(before: a, label: "Dividir")
    _ = history.undo(current: b)
    history.record(before: a, label: "Eliminar")
    #expect(!history.canRedo)
}

@Test func undoOnEmptyReturnsNil() {
    var history = EditHistory()
    #expect(!history.canUndo)
    #expect(history.undo(current: Project(name: "x")) == nil)
    #expect(history.redo(current: Project(name: "x")) == nil)
}

@Test func undoLabelReflectsLastAction() {
    var history = EditHistory()
    let p = Project(name: "x")
    history.record(before: p, label: "Dividir")
    history.record(before: p, label: "Recortar")
    #expect(history.undoLabel == "Recortar")
    _ = history.undo(current: p)
    #expect(history.undoLabel == "Dividir")
}

@Test func undoIsUnlimited() {
    var history = EditHistory()
    var p = Project(name: "x")
    var states: [Project] = []
    for i in 0..<500 {
        states.append(p)
        history.record(before: p, label: "\(i)")
        p.name = "\(i)"
    }
    for expected in states.reversed() {
        p = history.undo(current: p)!
        #expect(p == expected)
    }
    #expect(!history.canUndo)
}
