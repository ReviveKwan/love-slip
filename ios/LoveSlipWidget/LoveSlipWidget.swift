import WidgetKit
import SwiftUI

struct LoveSlipEntry: TimelineEntry {
    let date: Date
    let partnerName: String
    let moodEmoji: String
    let letterPreview: String
    let daysTogether: Int
}

struct LoveSlipProvider: TimelineProvider {
    func placeholder(in context: Context) -> LoveSlipEntry {
        LoveSlipEntry(
            date: Date(),
            partnerName: "另一半",
            moodEmoji: "💌",
            letterPreview: "打开 App 写一封信",
            daysTogether: 1
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (LoveSlipEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LoveSlipEntry>) -> Void) {
        let entry = loadEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> LoveSlipEntry {
        let defaults = UserDefaults(suiteName: "group.com.loveslip.shared")
        return LoveSlipEntry(
            date: Date(),
            partnerName: defaults?.string(forKey: "partnerName") ?? "等待另一半",
            moodEmoji: defaults?.string(forKey: "moodEmoji") ?? "💌",
            letterPreview: defaults?.string(forKey: "letterPreview") ?? "打开 App 写一封信",
            daysTogether: defaults?.integer(forKey: "daysTogether") ?? 0
        )
    }
}

struct LoveSlipWidgetView: View {
    var entry: LoveSlipEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(entry.moodEmoji)  \(entry.partnerName)")
                    .font(.headline)
                Spacer()
                Text("D\(entry.daysTogether)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color(red: 0.88, green: 0.11, blue: 0.28))
            }
            Text(entry.letterPreview)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            Spacer(minLength: 0)
        }
        .padding()
    }
}

@main
struct LoveSlipWidget: Widget {
    let kind = "LoveSlipWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LoveSlipProvider()) { entry in
            LoveSlipWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Love Slip")
        .description("另一半心情、信件与在一起天数")
        .supportedFamilies([.systemMedium])
    }
}
