import SwiftUI

// Кореневий екран: вкладки внизу, як у більшості застосунків
struct ContentView: View
{
    @State private var viewModel = EarthImageViewModel()

    var body: some View
    {
        TabView
        {
            HomeView(viewModel: viewModel)
                .tabItem { Label("Земля", systemImage: "globe.europe.africa") }
            FavoritesView(viewModel: viewModel)
                .tabItem { Label("Улюблені", systemImage: "heart") }
            NavigationStack
            {
                SettingsView()
            }
            .tabItem { Label("Налаштування", systemImage: "gearshape") }
        }
    }
}

struct HomeView: View
{
    let viewModel: EarthImageViewModel
    @State private var showCalendar = false

    var body: some View
    {
        NavigationStack
        {
            content
                .navigationTitle(viewModel.selectedDate ?? "Земля")
                .toolbar
                {
                    Button { showCalendar = true } label:
                    {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel("Обрати дату")
                    .disabled(viewModel.availableDates.isEmpty)
                }
                .navigationDestination(for: EarthImage.self)
                { item in
                    PhotoPager(items: viewModel.images, start: item, viewModel: viewModel)
                }
                .sheet(isPresented: $showCalendar)
                {
                    CalendarView(available: viewModel.availableDates,
                                 selected: viewModel.selectedDate)
                    { date in
                        showCalendar = false
                        Task { await viewModel.load(date: date) }
                    }
                    .presentationDetents([.medium, .large])
                }
                .task { await viewModel.start() }
        }
    }

    private var collectionBinding: Binding<ImageCollection>
    {
        Binding(
            get: { viewModel.collection },
            set: { value in Task { await viewModel.change(to: value) } }
        )
    }

    @ViewBuilder private var content: some View
    {
        if viewModel.isLoading
        {
            ProgressView("Завантаження…")
        }
        else if let message = viewModel.errorMessage
        {
            ContentUnavailableView
            {
                Label("Помилка", systemImage: "wifi.exclamationmark")
            }
            description:
            {
                Text(message)
            }
            actions:
            {
                Button("Повторити") { Task { await viewModel.retry() } }
            }
        }
        else if viewModel.images.isEmpty
        {
            ContentUnavailableView("Немає знімків", systemImage: "globe")
        }
        else
        {
            List
            {
                Picker("Кольори", selection: collectionBinding)
                {
                    ForEach(ImageCollection.allCases)
                    { value in
                        Text(value.title).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                NavigationLink
                {
                    AnimationView(images: viewModel.images)
                }
                label:
                {
                    Label("Анімація доби", systemImage: "play.circle")
                }
                ForEach(viewModel.images)
                { item in
                    ImageRow(item: item, viewModel: viewModel)
                }
            }
        }
    }
}

// Рядок списку: свайп ліворуч додає або прибирає з улюблених
struct ImageRow: View
{
    let item: EarthImage
    let viewModel: EarthImageViewModel

    var body: some View
    {
        let isFavorite = viewModel.isFavorite(item)
        NavigationLink(value: item)
        {
            HStack(spacing: 12)
            {
                CachedImage(url: item.url(folder: "thumbs"))
                    .frame(width: 80, height: 80)
                VStack(alignment: .leading)
                {
                    Text(item.date.suffix(8)).font(.headline)
                    Text(item.caption).font(.caption)
                        .foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                Button
                {
                    viewModel.toggleFavorite(item)
                }
                label:
                {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(.pink)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(isFavorite ? "Прибрати з улюблених" : "Додати в улюблені")
            }
        }
        .swipeActions(edge: .trailing)
        {
            Button(role: isFavorite ? ButtonRole.destructive : nil)
            {
                viewModel.toggleFavorite(item)
            }
            label:
            {
                Label(isFavorite ? "Прибрати" : "В улюблені",
                      systemImage: isFavorite ? "heart.slash" : "heart")
            }
            .tint(.pink)
        }
    }
}

// Власний NavigationStack виправляє перехід на знімок з улюблених
struct FavoritesView: View
{
    let viewModel: EarthImageViewModel

    var body: some View
    {
        NavigationStack
        {
            Group
            {
                if viewModel.favorites.isEmpty
                {
                    ContentUnavailableView("Ще немає улюблених", systemImage: "heart",
                                           description: Text("Свайпніть знімок ліворуч у списку, щоб додати його."))
                }
                else
                {
                    List
                    {
                        ForEach(viewModel.favorites)
                        { item in
                            ImageRow(item: item, viewModel: viewModel)
                        }
                    }
                }
            }
            .navigationTitle("Улюблені")
            .navigationDestination(for: EarthImage.self)
            { item in
                PhotoPager(items: viewModel.favorites, start: item, viewModel: viewModel)
            }
        }
    }
}

// Галерея: свайп убік перемикає знімок, колесико або палець гортають дані
struct PhotoPager: View
{
    let items: [EarthImage]
    let viewModel: EarthImageViewModel

    @State private var selection: String?

    init(items: [EarthImage], start: EarthImage, viewModel: EarthImageViewModel)
    {
        self.items = items
        self.viewModel = viewModel
        _selection = State(initialValue: start.id)
    }

    private var index: Int?
    {
        items.firstIndex { $0.id == selection }
    }

    var body: some View
    {
        ScrollView(.horizontal)
        {
            LazyHStack(spacing: 0)
            {
                ForEach(items)
                { item in
                    PhotoPage(item: item)
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id(item.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $selection)
        .scrollIndicators(.hidden)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar
        {
            Button { move(-1) } label:
            {
                Image(systemName: "chevron.left")
            }
            .disabled(index == nil || index == 0)
            .accessibilityLabel("Попередній знімок")
            Button { move(1) } label:
            {
                Image(systemName: "chevron.right")
            }
            .disabled(index == nil || index == items.count - 1)
            .accessibilityLabel("Наступний знімок")
            if let current = items.first(where: { $0.id == selection })
            {
                Button { viewModel.toggleFavorite(current) } label:
                {
                    Image(systemName: viewModel.isFavorite(current) ? "heart.fill" : "heart")
                }
                .accessibilityLabel("Улюблене")
                if let url = current.shareURL
                {
                    ShareLink(item: url, subject: Text("Знімок Землі"),
                              message: Text("\(current.caption) (\(current.date))"))
                }
            }
        }
    }

    private var title: String
    {
        guard let index else { return "Знімок" }
        return "\(index + 1) з \(items.count)"
    }

    private func move(_ step: Int)
    {
        guard let index, items.indices.contains(index + step) else { return }
        withAnimation
        {
            selection = items[index + step].id
        }
    }
}

// Одна сторінка галереї з усіма даними про знімок
struct PhotoPage: View
{
    let item: EarthImage

    var body: some View
    {
        ScrollView
        {
            VStack(alignment: .leading, spacing: 12)
            {
                NavigationLink
                {
                    ZoomView(item: item)
                }
                label:
                {
                    CachedImage(url: item.url(folder: "jpg"))
                        .frame(minHeight: 300)
                }
                .accessibilityLabel("Відкрити знімок на весь екран")
                Text(item.date).font(.headline)
                Text(item.caption)
                Label("Широта \(item.centroidCoordinates.lat, specifier: "%.2f"), довгота \(item.centroidCoordinates.lon, specifier: "%.2f")",
                      systemImage: "location")
                    .foregroundStyle(.secondary)
                DistanceSection(item: item)
                MapSection(coordinates: item.centroidCoordinates)
            }
            .padding()
        }
    }
}

// Власний календар
struct CalendarView: View
{
    let available: Set<String>
    let onSelect: (String) -> Void
    let selected: String?
    @State private var year: Int
    @State private var month: Int

    private let calendar = Calendar(identifier: .gregorian)
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let monthNames = ["Січень", "Лютий", "Березень", "Квітень", "Травень", "Червень",
                              "Липень", "Серпень", "Вересень", "Жовтень", "Листопад", "Грудень"]

    init(available: Set<String>, selected: String?, onSelect: @escaping (String) -> Void)
    {
        self.available = available
        self.selected = selected
        self.onSelect = onSelect
        let parts = (selected ?? "2015-06-13").split(separator: "-").compactMap { Int($0) }
        _year = State(initialValue: parts[0])
        _month = State(initialValue: parts[1])
    }

    private var firstDay: Date
    {
        calendar.date(from: DateComponents(year: year, month: month, day: 1))!
    }

    // nil = порожня клітинка перед 1-м числом (тиждень з понеділка)
    private var cells: [Int?]
    {
        let offset = (calendar.component(.weekday, from: firstDay) + 5) % 7
        let count = calendar.range(of: .day, in: .month, for: firstDay)!.count
        return Array(repeating: nil, count: offset) + (1...count).map { $0 }
    }

    var body: some View
    {
        ScrollView
        {
            VStack(spacing: 16)
            {
                HStack
                {
                    arrow("chevron.left.2", "Попередній рік") { year -= 1 }
                    arrow("chevron.left", "Попередній місяць") { shift(-1) }
                    Spacer()
                    Text("\(monthNames[month - 1]) \(String(year))").font(.headline)
                    Spacer()
                    arrow("chevron.right", "Наступний місяць") { shift(1) }
                    arrow("chevron.right.2", "Наступний рік") { year += 1 }
                }
                LazyVGrid(columns: columns, spacing: 8)
                {
                    ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"], id: \.self)
                    {
                        Text($0).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                        if let day
                        {
                            dayButton(day)
                        }
                        else
                        {
                            Color.clear.frame(height: 44)
                        }
                    }
                }
            }
            .padding()
        }
    }

    private func arrow(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View
    {
        Button(action: action)
        {
            Image(systemName: icon).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    private func dayButton(_ day: Int) -> some View
    {
        let key = String(format: "%04d-%02d-%02d", year, month, day)
        let enabled = available.contains(key)
        return Button { onSelect(key) } label:
        {
            Text("\(day)")
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(key == selected ? Color.accentColor.opacity(0.25) : .clear, in: Circle())
        }
        .disabled(!enabled)
    }

    private func shift(_ value: Int)
    {
        let date = calendar.date(byAdding: .month, value: value, to: firstDay)!
        year = calendar.component(.year, from: date)
        month = calendar.component(.month, from: date)
    }
}

#Preview {
    ContentView()
}
