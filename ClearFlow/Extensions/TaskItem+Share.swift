//
//  TaskItem+Share.swift
//  ClearFlow
//

import Foundation
import PencilKit
import UIKit

struct TaskShareURLs {
    let text: URL
    let images: [URL]
    let audio: URL?
    let documents: [URL]

    var all: [URL] {
        var list: [URL] = [text]
        list.append(contentsOf: images)
        if let audio { list.append(audio) }
        list.append(contentsOf: documents)
        return list
    }
}

extension TaskItem {
    var shareableText: String {
        var lines: [String] = []
        lines.append(title)
        lines.append("")

        let dueLabel = String(localized: "share.due", defaultValue: "Due")
        lines.append("\(dueLabel): \(dueDate.formatted(date: .long, time: .shortened))")

        if completed {
            lines.append(String(localized: "share.status.completed", defaultValue: "Status: Completed"))
        } else if isOverdue {
            lines.append(String(localized: "share.status.overdue", defaultValue: "Status: Overdue"))
        }

        if notNullTags.isEmpty == false {
            let label = String(localized: "share.tags", defaultValue: "Tags")
            lines.append("\(label): \(notNullTags.map(\.label).joined(separator: ", "))")
        }

        if notes.isEmpty == false {
            lines.append("")
            lines.append(String(localized: "share.notes", defaultValue: "Notes:"))
            lines.append(notes)
        }

        if notNullChecklist.isEmpty == false {
            lines.append("")
            lines.append(String(localized: "share.checklist", defaultValue: "Checklist:"))
            let sorted = notNullChecklist.sorted(by: { $0.order < $1.order })
            for item in sorted {
                lines.append("- [\(item.completed ? "x" : " ")] \(item.title)")
            }
        }

        return lines.joined(separator: "\n")
    }

    @MainActor
    func makeShareURLs() throws -> TaskShareURLs {
        let fileManager = FileManager.default
        let baseDir = fileManager.temporaryDirectory
            .appendingPathComponent("TaskShare-\(id.uuidString)", isDirectory: true)

        if fileManager.fileExists(atPath: baseDir.path) {
            try fileManager.removeItem(at: baseDir)
        }
        try fileManager.createDirectory(at: baseDir, withIntermediateDirectories: true)

        let safeTitle = sanitizedFileName(title.isEmpty ? "Task" : title)
        let textURL = baseDir.appendingPathComponent("\(safeTitle).txt")
        try shareableText.write(to: textURL, atomically: true, encoding: .utf8)

        var imageURLs: [URL] = []
        for (index, data) in images.enumerated() {
            let url = baseDir.appendingPathComponent("image-\(index + 1).jpg")
            try data.write(to: url)
            imageURLs.append(url)
        }

        if let drawingData,
           let drawing = try? PKDrawing(data: drawingData),
           drawing.bounds.isEmpty == false,
           let pngData = drawing.image(from: drawing.bounds, scale: 2.0).pngData() {
            let url = baseDir.appendingPathComponent("drawing.png")
            try pngData.write(to: url)
            imageURLs.append(url)
        }

        var audioURL: URL?
        if let audio = audioRecording {
            let url = baseDir.appendingPathComponent("audio-note.m4a")
            try audio.write(to: url)
            audioURL = url
        }

        var documentURLs: [URL] = []
        for (index, data) in documents.enumerated() {
            let raw = index < documentNames.count ? documentNames[index] : "document-\(index + 1)"
            let safeName = sanitizedFileName(raw)
            let url = baseDir.appendingPathComponent(safeName)
            try data.write(to: url)
            documentURLs.append(url)
        }

        return TaskShareURLs(
            text: textURL,
            images: imageURLs,
            audio: audioURL,
            documents: documentURLs
        )
    }

    private func sanitizedFileName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-")
        return cleaned.isEmpty ? "file" : cleaned
    }
}
