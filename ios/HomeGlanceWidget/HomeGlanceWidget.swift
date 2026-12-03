import SwiftUI
import WidgetKit

private let appGroupId = "group.com.home.homeHelper"

struct HomeGlanceEntry: TimelineEntry {
  let date: Date
  let budgetTitle: String
  let budgetValue: String
  let budgetHint: String
  let medsTitle: String
  let medsValue: String
  let medsHint: String
}

struct HomeGlanceProvider: TimelineProvider {
  func placeholder(in context: Context) -> HomeGlanceEntry { sample() }

  func getSnapshot(in context: Context, completion: @escaping (HomeGlanceEntry) -> Void) {
    completion(load())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<HomeGlanceEntry>) -> Void) {
    let entry = load()
    let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
    completion(Timeline(entries: [entry], policy: .after(next)))
  }

  private func load() -> HomeGlanceEntry {
    let d = UserDefaults(suiteName: appGroupId)
    return HomeGlanceEntry(
      date: Date(),
      budgetTitle: d?.string(forKey: "widget_budget_title") ?? "فاضل الميزانية",
      budgetValue: d?.string(forKey: "widget_budget_value") ?? "—",
      budgetHint: d?.string(forKey: "widget_budget_hint") ?? "",
      medsTitle: d?.string(forKey: "widget_meds_title") ?? "دوا النهارده",
      medsValue: d?.string(forKey: "widget_meds_value") ?? "—",
      medsHint: d?.string(forKey: "widget_meds_hint") ?? ""
    )
  }

  private func sample() -> HomeGlanceEntry {
    HomeGlanceEntry(
      date: Date(),
      budgetTitle: "فاضل الميزانية",
      budgetValue: "6000 ج",
      budgetHint: "0 من 6000 ج",
      medsTitle: "دوا النهارده",
      medsValue: "3 فاضلين",
      medsHint: "ميب · 8:00 ص"
    )
  }
}

struct HomeGlanceWidgetEntryView: View {
  var entry: HomeGlanceEntry

  var body: some View {
    HStack(alignment: .top, spacing: 0) {
      panel(
        title: entry.budgetTitle,
        value: entry.budgetValue,
        hint: entry.budgetHint,
        accent: Color(red: 0.79, green: 0.24, blue: 0.42)
      )

      Rectangle()
        .fill(Color.gray.opacity(0.25))
        .frame(width: 1)
        .padding(.vertical, 2)

      panel(
        title: entry.medsTitle,
        value: entry.medsValue,
        hint: entry.medsHint,
        accent: Color(red: 0.18, green: 0.55, blue: 0.45)
      )
    }
    .padding(12)
  }

  private func panel(title: String, value: String, hint: String, accent: Color) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(title)
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(accent)
        .lineLimit(1)

      Text(value)
        .font(.system(size: 20, weight: .bold))
        .foregroundColor(.primary)
        .lineLimit(1)
        .minimumScaleFactor(0.65)

      Text(hint)
        .font(.system(size: 11, weight: .regular))
        .foregroundColor(.secondary)
        .lineLimit(2)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 6)
  }
}

struct HomeGlanceWidget: Widget {
  let kind = "HomeGlanceWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: HomeGlanceProvider()) { entry in
      ZStack {
        Color(.systemBackground)
        HomeGlanceWidgetEntryView(entry: entry)
      }
    }
    .configurationDisplayName("بيتنا")
    .description("فاضل الميزانية ودوا النهارده")
    .supportedFamilies([.systemMedium])
  }
}
