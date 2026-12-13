#if DEBUG
import SwiftData
import SwiftUI

// App Store screenshots, made from the app's real screens with the demo
// data (see `DemoData`).
// Each page is drawn for one of the sizes App Store Connect asks for (see
// `StoreDevice`), around the app screen in that device's frame. The
// previews below are for designing; launch with `-StoreExport YES` to
// write every page in every size (see `StoreExport`).

/// The devices App Store Connect takes screenshots for.
enum StoreDevice: String, CaseIterable {
    /// 6.9" iPhone: 1320 × 2868.
    case iPhone
    /// 6.3" iPhone ("medium display"): 1206 × 2622.
    case iPhoneMedium
    /// iPhone Duo, folded: 1398 × 2034.
    case duoFolded
    /// iPhone Duo, unfolded: 2007 × 2853.
    case duoUnfolded
    /// 13" iPad: 2064 × 2752.
    case iPad

    /// The page in points; also the depicted device's screen.
    var size: CGSize {
        switch self {
        case .iPhone: CGSize(width: 440, height: 956)
        case .iPhoneMedium: CGSize(width: 402, height: 874)
        case .duoFolded: CGSize(width: 466, height: 678)
        case .duoUnfolded: CGSize(width: 669, height: 951)
        case .iPad: CGSize(width: 1032, height: 1376)
        }
    }

    var scale: CGFloat { self == .iPad ? 2 : 3 }

    /// Whether Home and Projects show their split views, as
    /// `AdaptiveHomeScreen` does: only on windows at least 800 points wide,
    /// so the unfolded Duo shows the single-column screens.
    var showsSplitView: Bool { self == .iPad }

    /// iPhones with a Dynamic Island, where the callouts sit.
    var hasIsland: Bool { self == .iPhone || self == .iPhoneMedium }

    var folder: String {
        switch self {
        case .iPhone: "iPhone 6.9"
        case .iPhoneMedium: "iPhone 6.3"
        case .duoFolded: "iPhone Duo folded"
        case .duoUnfolded: "iPhone Duo unfolded"
        case .iPad: "iPad 13"
        }
    }

    var sizeClass: UserInterfaceSizeClass {
        switch self {
        case .iPhone, .iPhoneMedium, .duoFolded: .compact
        case .duoUnfolded, .iPad: .regular
        }
    }

    /// The screen's corner radius, as in the simulator's screen masks.
    var cornerRadius: CGFloat {
        switch self {
        case .iPhone, .iPhoneMedium: 62
        case .duoFolded: 59
        case .duoUnfolded: 56
        case .iPad: 20
        }
    }

    /// Each corner of the screen. Folded, the iPhone Duo's screen has
    /// tight corners along the spine, on the left.
    var cornerRadii: RectangleCornerRadii {
        if self == .duoFolded {
            return RectangleCornerRadii(topLeading: 8, bottomLeading: 8, bottomTrailing: 59, topTrailing: 59)
        }
        return RectangleCornerRadii(topLeading: cornerRadius, bottomLeading: cornerRadius, bottomTrailing: cornerRadius, topTrailing: cornerRadius)
    }

    /// Folded, the iPhone Duo's camera is a cutout in the top right corner,
    /// with the time and icons in a column under it. The app fills the
    /// screen and keeps its content clear of that column.
    var hasSideStatus: Bool { self == .duoFolded }

    var bezel: CGFloat {
        switch self {
        case .iPhone, .iPhoneMedium: 12
        case .duoFolded, .duoUnfolded: 12
        case .iPad: 22
        }
    }

    var statusBarHeight: CGFloat {
        switch self {
        case .iPhone, .iPhoneMedium: 62
        case .duoFolded, .duoUnfolded: 40
        case .iPad: 32
        }
    }

    /// Text on the page grows with it, from the iPhone's.
    var unit: CGFloat { min(size.width / 440, size.height / 956) }
}

extension EnvironmentValues {
    @Entry var storeDevice = StoreDevice.iPhone
    /// The app screen drawn on its own, by the system, on a folded iPhone
    /// Duo: with the tab bar and toolbars in its vertical bar.
    @Entry var storeScreenSnapshot: UIImage? = nil
}

/// One App Store page: a headline over the brand gradient and the screen
/// in the device's frame.
struct StoreShot<Screen: View>: View {
    let headline: LocalizedStringKey
    let subheadline: LocalizedStringKey
    var callout: Callout?
    /// Behind the status bar and home indicator: the screen's own color.
    var screenBackground: Color = Color(uiColor: .systemBackground)
    @ViewBuilder let screen: Screen

    @Environment(\.storeDevice) private var device

    /// A pill that floats over the phone's edge, pointing out what's on
    /// screen. Only on iPhone: elsewhere the screen is laid out differently.
    struct Callout {
        let symbol: String
        let text: LocalizedStringKey
        var color: Color = .accentColor
        var edge: HorizontalEdge = .leading
        /// How far it sticks out past the phone's edge.
        var overhang: CGFloat = 22
        /// Its top, in points of the iPhone screen.
        var y: CGFloat
        /// Its top on the 6.3" iPhone, where text wraps sooner, if different.
        var mediumY: CGFloat?
    }

    var body: some View {
        let unit = device.unit
        VStack(spacing: 24 * unit) {
            VStack(spacing: 10 * unit) {
                Text(headline)
                    .font(.system(size: 42 * unit, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subheadline)
                    .font(.system(size: 19 * unit, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 400 * unit)
                    .padding(.horizontal, 28 * unit)
            }
            .foregroundStyle(.white)
            .padding(.top, 52 * unit)

            GeometryReader { space in
                let outer = CGSize(
                    width: device.size.width + device.bezel * 2,
                    height: device.size.height + device.bezel * 2
                )
                let scale = min(space.size.height / outer.height, space.size.width * 0.86 / outer.width)
                DeviceFrame(device: device, background: screenBackground) {
                    screen
                }
                .scaleEffect(scale, anchor: .top)
                .frame(width: outer.width * scale, height: outer.height * scale, alignment: .top)
                .overlay(alignment: callout?.edge == .trailing ? .topTrailing : .topLeading) {
                    if let callout, device.hasIsland {
                        let y = device == .iPhoneMedium ? (callout.mediumY ?? callout.y) : callout.y
                        CalloutPill(callout: callout)
                            // Narrower on the 6.3" page, like its screen.
                            .scaleEffect(device.unit, anchor: callout.edge == .trailing ? .topTrailing : .topLeading)
                            // Kept above the home indicator on shorter screens.
                            .offset(x: callout.edge == .trailing ? callout.overhang : -callout.overhang, y: (min(y, device.size.height - 94) + device.bezel) * scale)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.bottom, 16 * unit)
        }
        .frame(width: device.size.width, height: device.size.height, alignment: .top)
        .background { StoreBackground() }
        .clipped()
        .environment(\.colorScheme, .light)
    }
}

/// The device at full size: the app screen with a status bar and home
/// indicator, under a black frame with a screen-shaped hole. The frame is
/// drawn on top, so nothing the screen draws shows past its corners.
private struct DeviceFrame<Screen: View>: View {
    let device: StoreDevice
    let background: Color
    @ViewBuilder let screen: Screen

    @Environment(\.storeScreenSnapshot) private var snapshot

    var body: some View {
        let outer = device.cornerRadii.grown(by: device.bezel)
        content
            .frame(width: device.size.width, height: device.size.height)
            .background(background)
            .padding(device.bezel)
            .overlay {
                Bezel(radii: device.cornerRadii, width: device.bezel)
                    .fill(.black, style: FillStyle(eoFill: true))
            }
            .overlay(alignment: .top) { camera }
            .overlay {
                UnevenRoundedRectangle(cornerRadii: outer, style: .continuous)
                    .strokeBorder(.white.opacity(0.3), lineWidth: 2)
            }
            .clipShape(UnevenRoundedRectangle(cornerRadii: outer, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 30, y: 18)
    }

    /// The screen between a status bar and the home indicator, or, on the
    /// folded Duo, filling the screen beside the status column.
    @ViewBuilder private var content: some View {
        if device.hasSideStatus, let snapshot {
            Image(uiImage: snapshot)
                .resizable()
                .overlay(alignment: .topTrailing) { SideStatus() }
        } else if device.hasSideStatus {
            SafeAreaHost(insets: UIEdgeInsets(top: 20, left: 0, bottom: 16, right: 64)) {
                screen
                    .environment(\.horizontalSizeClass, device.sizeClass)
            }
            .overlay(alignment: .topTrailing) { SideStatus() }
        } else {
            VStack(spacing: 0) {
                StatusBar(device: device)
                screen
                    .environment(\.horizontalSizeClass, device.sizeClass)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Capsule()
                    .fill(.black)
                    .frame(width: device == .iPad ? 300 : 140, height: 5)
                    .frame(height: 22)
            }
        }
    }

    /// The Dynamic Island on iPhone; a lens in the frame elsewhere. The
    /// folded Duo's camera is in its status column.
    @ViewBuilder private var camera: some View {
        if device.hasSideStatus {
            EmptyView()
        } else if device.hasIsland {
            Capsule()
                .fill(.black)
                .frame(width: 126, height: 37)
                .padding(.top, device.bezel + 11)
        } else {
            Circle()
                .fill(Color(white: 0.12))
                .frame(width: 8, height: 8)
                .padding(.top, (device.bezel - 8) / 2)
        }
    }
}

/// A rounded frame of `width` around a screen with `radii` corners;
/// filled even-odd, the screen is a hole.
private nonisolated struct Bezel: Shape {
    let radii: RectangleCornerRadii
    let width: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addPath(UnevenRoundedRectangle(cornerRadii: radii.grown(by: width), style: .continuous).path(in: rect))
        path.addPath(UnevenRoundedRectangle(cornerRadii: radii, style: .continuous).path(in: rect.insetBy(dx: width, dy: width)))
        return path
    }
}

private extension RectangleCornerRadii {
    /// The radii of a shape `amount` larger all round.
    nonisolated func grown(by amount: CGFloat) -> RectangleCornerRadii {
        RectangleCornerRadii(
            topLeading: topLeading + amount,
            bottomLeading: bottomLeading + amount,
            bottomTrailing: bottomTrailing + amount,
            topTrailing: topTrailing + amount
        )
    }
}

/// The folded iPhone Duo's camera cutout in the top right corner, with
/// the time and icons stacked under it, as the device shows them.
private struct SideStatus: View {
    var body: some View {
        VStack(spacing: 8) {
            Circle()
                .fill(.black)
                .frame(width: 37, height: 37)
            Text("9:41")
                .font(.system(size: 15, weight: .semibold))
                .padding(.top, 4)
            Image(systemName: "wifi")
                .font(.system(size: 15, weight: .semibold))
            Image(systemName: "battery.100percent")
                .font(.system(size: 19))
        }
        .foregroundStyle(.black)
        .frame(width: 60)
        // The cutout's center sits 49 points from the right and 48 down.
        .padding(.top, 29.5)
        .padding(.trailing, 19)
        .allowsHitTesting(false)
    }
}

/// Shows `content` in its own hosting controller with a UIKit safe area of
/// `insets`, so navigation bars and toolbars keep clear of it too, as they
/// do of the folded Duo's status column. The page's environment (its
/// sample data) is passed along.
private struct SafeAreaHost<Content: View>: UIViewControllerRepresentable {
    let insets: UIEdgeInsets
    @ViewBuilder let content: Content

    func makeUIViewController(context: Context) -> UIHostingController<AnyView> {
        let controller = UIHostingController(rootView: hosted(context))
        controller.additionalSafeAreaInsets = insets
        controller.view.backgroundColor = .clear
        return controller
    }

    func updateUIViewController(_ controller: UIHostingController<AnyView>, context: Context) {
        controller.rootView = hosted(context)
        controller.additionalSafeAreaInsets = insets
    }

    private func hosted(_ context: Context) -> AnyView {
        AnyView(content.environment(\.self, context.environment))
    }
}

/// ClearFlow's icon colors: periwinkle deepening to indigo toward the
/// bottom, with soft light behind the headline and a pink glow.
private struct StoreBackground: View {
    var body: some View {
        GeometryReader { space in
            let width = space.size.width
            LinearGradient(
                colors: [
                    Color(red: 0.55, green: 0.52, blue: 1.0),
                    Color.sky.mix(with: .black, by: 0.25)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: width * 0.73)
                    .blur(radius: width * 0.16)
                    .offset(x: width * 0.25, y: -width * 0.2)
            }
            .overlay(alignment: .leading) {
                Circle()
                    .fill(Color.sunset.opacity(0.45))
                    .frame(width: width * 0.68)
                    .blur(radius: width * 0.2)
                    .offset(x: -width * 0.34, y: width * 0.27)
            }
        }
    }
}

private struct CalloutPill<Screen: View>: View {
    let callout: StoreShot<Screen>.Callout

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: callout.symbol)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(callout.color, in: .circle)
            Text(callout.text)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
        }
        .padding(.leading, 8)
        .padding(.trailing, 18)
        .padding(.vertical, 8)
        .background(.white, in: .capsule)
        .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
    }
}

/// 9:41, like Apple's own screenshots. On iPhone the time and icons sit
/// either side of the Dynamic Island, centered on it.
private struct StatusBar: View {
    let device: StoreDevice

    var body: some View {
        let isPhone = device.hasIsland
        HStack(spacing: 0) {
            Text(device == .iPad ? "9:41  Tue Jan 9" : "9:41")
                .font(.system(size: isPhone ? 17 : 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: isPhone ? .center : .leading)
            if isPhone {
                // The Dynamic Island, drawn by the frame.
                Color.clear.frame(width: 126)
            } else {
                Spacer()
            }
            HStack(spacing: 6) {
                Image(systemName: "cellularbars")
                Image(systemName: "wifi")
                Image(systemName: "battery.100percent")
                    .font(.system(size: isPhone ? 22 : 19))
            }
            .font(.system(size: isPhone ? 15 : 13, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: isPhone ? .center : .trailing)
        }
        .foregroundStyle(.black)
        .padding(.horizontal, isPhone ? 10 : 24)
        // Centered on the island (11 points down, 37 tall), or on the bar.
        .frame(height: isPhone ? 37 : device.statusBarHeight)
        .padding(.top, isPhone ? 11 : 0)
        .frame(height: device.statusBarHeight, alignment: .top)
        .allowsHitTesting(false)
    }
}

// MARK: - Sample data
/// The demo store: a busy day of tasks and three projects, in memory.
@MainActor
enum StoreSample {
    static func container() -> ModelContainer {
        // Home shows the tutorial until it's been seen.
        UserDefaults.standard.set(false, forKey: "showTutorial")
        let container = DemoData.makeContainer()
        branchFeaturedProject(in: container)
        return container
    }

    /// The demo project's steps form one chain, which the mind map lays out
    /// as a row too wide for any screen. Two starting points that meet at
    /// the launch give it three columns instead.
    private static func branchFeaturedProject(in container: ModelContainer) {
        guard let project = featuredProject(in: container) else { return }
        let steps = project.notNullTasks.sorted { $0.order < $1.order }
        guard steps.count == 5 else { return }
        let (domain, design, caseStudies, build, launch) = (steps[0], steps[1], steps[2], steps[3], steps[4])
        domain.dependsOn = []
        design.dependsOn = []
        caseStudies.dependsOn = [design]
        build.dependsOn = [domain, design]
        launch.dependsOn = [caseStudies, build]
        try? container.mainContext.save()
    }

    /// Tasks outside projects, by due date, as Home lists them.
    static func homeTasks(in container: ModelContainer) -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.project == nil },
            sortBy: [SortDescriptor(\.dueDate)]
        )
        return (try? container.mainContext.fetch(descriptor)) ?? []
    }

    static func featuredTask(in container: ModelContainer) -> TaskItem? {
        homeTasks(in: container).first { $0.title == DemoData.featuredTaskTitle }
    }

    static func featuredProject(in container: ModelContainer) -> Project? {
        let projects = (try? container.mainContext.fetch(FetchDescriptor<Project>())) ?? []
        return projects.first { $0.name == DemoData.featuredProjectName }
    }
}

// MARK: - Pages

/// The App Store pages, in order. Launch with `-StoreShot 1` (to 6) to show
/// one full screen as an iPhone page.
enum StorePage: Int, CaseIterable {
    case home = 1, task, ai, project, mindMap, focus

    /// The page given with `-StoreShot`, if any.
    static var launched: StorePage? {
        StorePage(rawValue: UserDefaults.standard.integer(forKey: "StoreShot"))
    }

    /// Made once, so its sample data stays put.
    @MainActor func makeView(for device: StoreDevice = .iPhone, snapshot: UIImage? = nil) -> AnyView {
        let container = StoreSample.container()
        return AnyView(
            StoreShot(
                headline: headline,
                subheadline: subheadline(for: device),
                callout: callout
            ) {
                screen(in: container, splits: device.showsSplitView)
            }
            .modelContainer(container)
            .environment(\.storeDevice, device)
            .environment(\.storeScreenSnapshot, snapshot)
        )
    }

    var headline: LocalizedStringKey {
        switch self {
        case .home: "Your day,\nclear and calm"
        case .task: "Every detail\nin one place"
        case .ai: "Turn any goal\ninto a plan"
        case .project: "Big projects,\nsmall steps"
        case .mindMap: "See how it\nall connects"
        case .focus: "Stay in\nthe zone"
        }
    }

    func subheadline(for device: StoreDevice) -> LocalizedStringKey {
        switch self {
        case .home: "Plan each day, check things off and watch your week fill with progress."
        case .task: "Checklists, notes, photos, files and voice memos for every task."
        case .ai: device == .iPad
            ? "Apple Intelligence breaks it into tasks and checklists, privately on your iPad."
            : "Apple Intelligence breaks it into tasks and checklists, privately on your iPhone."
        case .project: "Group tasks into projects and track how far along you are."
        case .mindMap: "Link the steps that depend on each other and see what's next."
        case .focus: "A focus timer for any task, with breaks built in."
        }
    }

    var callout: StoreShot<AnyView>.Callout? {
        switch self {
        case .ai: .init(symbol: "lock.fill", text: "Private, on-device AI", color: .sky, edge: .trailing, overhang: 44, y: 581, mediumY: 741)
        case .home, .task, .project, .mindMap, .focus: nil
        }
    }

    /// The app screen alone, with its sample data in `container`. With
    /// `splits`, Home and Projects are the split views the app uses on iPad,
    /// with an item open.
    @MainActor func screen(in container: ModelContainer, splits: Bool = false) -> AnyView {
        let screen = bareScreen(in: container, splits: splits)
        // In the app these sit in its tab view, so they show its tab bar;
        // the AI sheet and the Focus timer cover it.
        switch self {
        case .home, .task: return AnyView(StoreTabs(selected: .tasks) { screen })
        case .project, .mindMap: return AnyView(StoreTabs(selected: .projects) { screen })
        case .ai, .focus: return screen
        }
    }

    @MainActor private func bareScreen(in container: ModelContainer, splits: Bool) -> AnyView {
        let isRegular = splits
        switch self {
        case .home:
            guard isRegular, let task = StoreSample.featuredTask(in: container) else {
                return AnyView(HomeScreen())
            }
            return AnyView(TasksSplit(tasks: StoreSample.homeTasks(in: container)) {
                TaskScreen(task: task, onEdit: {})
            })

        case .task:
            guard let task = StoreSample.featuredTask(in: container) else { return AnyView(EmptyView()) }
            // Full screen everywhere: on regular widths Home already shows
            // it beside the list.
            return AnyView(NavigationStack {
                TaskScreen(task: task, onEdit: {})
            })

        case .ai:
            return AnyView(AISample(tasks: StoreSample.homeTasks(in: container), splits: splits))

        case .project:
            guard let project = StoreSample.featuredProject(in: container) else { return AnyView(EmptyView()) }
            if isRegular {
                return AnyView(ProjectsSplit {
                    ProjectDetailScreen(project: project, onRouteSelected: { _ in })
                })
            }
            return AnyView(NavigationStack {
                ProjectDetailScreen(project: project, onRouteSelected: { _ in })
            })

        case .mindMap:
            guard let project = StoreSample.featuredProject(in: container) else { return AnyView(EmptyView()) }
            return AnyView(NavigationStack {
                MindMapSample(project: project)
            })

        case .focus:
            guard let task = StoreSample.featuredTask(in: container) else { return AnyView(EmptyView()) }
            return AnyView(FocusTimerScreen(task: task))
        }
    }
}

/// `AdaptiveHomeScreen`'s tabs, with `selected` showing `content`.
private struct StoreTabs<Content: View>: View {
    enum Tab: Hashable { case tasks, projects }

    let selected: Tab
    @ViewBuilder let content: Content

    var body: some View {
        TabView(selection: .constant(selected)) {
            SwiftUI.Tab("Daily Tasks", systemImage: "checklist", value: Tab.tasks) {
                if selected == .tasks { content }
            }
            SwiftUI.Tab("Projects", systemImage: "rectangle.3.group.fill", value: Tab.projects) {
                if selected == .projects { content }
            }
        }
    }
}

/// The mind map zoomed out, as with a pinch, so its three columns fit on
/// narrow screens too. Its toolbar still reaches the navigation bar.
private struct MindMapSample: View {
    let project: Project

    var body: some View {
        GeometryReader { space in
            // The map's canvas is at least 1000 points wide; a margin keeps the side nodes whole.
            let scale = min(1, max(0.5, space.size.width / 1050))
            ProjectMindMapScreen(project: project, onRouteSelected: { _ in })
                .frame(width: space.size.width / scale, height: space.size.height / scale)
                .scaleEffect(scale, anchor: .topLeading)
        }
    }
}

/// `SplitHomeScreen`'s layout, with a task open in the detail column.
private struct TasksSplit<Detail: View>: View {
    let tasks: [TaskItem]
    @ViewBuilder let detail: Detail

    @State private var viewModel = HomeViewModel()

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            ScreenBackground {
                TaskListContent(
                    tasks: tasks,
                    viewModel: viewModel,
                    subscriptionService: .shared,
                    onRouteSelected: { _ in }
                )
            }
            .navigationTitle(viewModel.title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {}
                }
                ToolbarItem {
                    Button("AI Suggestions", systemImage: "sparkles") {}
                }
                ToolbarItem {
                    Button("Add Task", systemImage: "plus") {}
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 420)
            .sidebarColumnBackground()
        } detail: {
            NavigationStack { detail }
        }
        .navigationSplitViewStyle(.balanced)
    }
}

/// `SplitProjectsScreen`'s layout, with a project open in the detail column.
private struct ProjectsSplit<Detail: View>: View {
    @ViewBuilder let detail: Detail

    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            ScreenBackground {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 16)], spacing: 16) {
                        ForEach(projects) { project in
                            ProjectCardButton(project: project) {}
                        }
                    }
                    .padding()
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Projects")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {}
                }
                ToolbarItem {
                    Button("Add Project", systemImage: "plus") {}
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 420)
            .sidebarColumnBackground()
        } detail: {
            NavigationStack { detail }
        }
        .navigationSplitViewStyle(.balanced)
    }
}

/// `AISuggestionSheet` after it has suggested tasks, over Home. The sheet
/// only reaches that state by asking the model, so the list is laid out
/// the same way here, with sample suggestions.
private struct AISample: View {
    let tasks: [TaskItem]
    let splits: Bool

    private let suggestions: [(title: String, notes: String, steps: [String])] = [
        ("Book the venue", "Find a space for 30 guests close to downtown.", ["Shortlist three venues", "Ask about prices", "Pay the deposit"]),
        ("Send the invitations", "Invite friends and family at least three weeks ahead.", ["Make the guest list", "Design the invite", "Send it out"]),
        ("Order the cake", "A chocolate cake with her name on top.", ["Pick a bakery", "Choose the flavor"])
    ]

    var body: some View {
        // Home, with its tab bar, dimmed under the sheet.
        StoreTabs(selected: .tasks) {
            if splits {
                TasksSplit(tasks: tasks) {
                    ContentUnavailableView("Select a Task", systemImage: "checklist", description: Text("Choose a task from the sidebar to view its details."))
                }
            } else {
                HomeScreen()
            }
        }
        .overlay { Color.black.opacity(0.2).ignoresSafeArea() }
        .overlay(alignment: splits ? .center : .bottom) {
            if splits {
                // A form sheet, as iPad shows it: a card in the middle.
                sheet
                    .frame(width: 580, height: 760)
                    .clipShape(.rect(cornerRadius: 36, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 30, y: 10)
            } else {
                sheet
                    .clipShape(.rect(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous))
                    .padding(.top, 18)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private var sheet: some View {
        NavigationStack {
            List {
                VStack(alignment: .leading, spacing: 12) {
                    Text("What do you want to achieve?")
                        .font(.title2)
                    Text("Plan a surprise birthday party for my sister")
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                    Button {} label: {
                        Label("Generate Tasks", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.glass)
                    .tint(.primary)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Suggested Tasks")
                        .font(.title2)
                    Text("Tap to select which tasks to create")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                ForEach(suggestions, id: \.title) { task in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(task.title)
                                .font(.headline)
                            Text(task.notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(task.steps, id: \.self) { step in
                                    HStack(spacing: 6) {
                                        Image(systemName: "circle")
                                            .font(.caption2)
                                        Text(step)
                                            .font(.caption)
                                    }
                                    .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.top, 2)
                        }
                    }
                    .listRowBackground(Color.clear)
                }

                Button {} label: {
                    Text("Create 3 Tasks")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .tint(.green)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top)
            }
            .listStyle(.plain)
            .scrollIndicators(.hidden)
            .scrollDisabled(true)
            .navigationTitle("AI Suggestions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem {
                    Button(role: .close) {}
                }
            }
        }
    }
}

// MARK: - Banners

/// The product page's landscape artwork: the header at its top, and the
/// image shown in search results instead of the first screenshots.
enum StoreBanner: String, CaseIterable {
    /// 3840 × 1646.
    case header
    /// 3840 × 2560.
    case searchResults

    /// In points, drawn at 2×.
    var size: CGSize {
        switch self {
        case .header: CGSize(width: 1920, height: 823)
        case .searchResults: CGSize(width: 1920, height: 1280)
        }
    }

    var fileName: String {
        switch self {
        case .header: "Header 3840x1646.png"
        case .searchResults: "Search Results 3840x2560.png"
        }
    }

    /// Made once, so its sample data stays put.
    @MainActor func makeView() -> AnyView {
        let container = StoreSample.container()
        return AnyView(
            StoreBannerView(
                banner: self,
                // Drawn that large, the task's toolbar glass comes out
                // grey in search results, so they show the focus timer.
                left: (self == .header ? StorePage.task : StorePage.focus).screen(in: container),
                center: StorePage.home.screen(in: container),
                right: StorePage.project.screen(in: container)
            )
            .modelContainer(container)
        )
    }
}

/// The name and headline, and a task (or the focus timer), Home and a
/// project side by side.
private struct StoreBannerView: View {
    let banner: StoreBanner
    let left: AnyView
    let center: AnyView
    let right: AnyView

    // Each phone at full size, frame included.
    private let phoneSize = CGSize(
        width: StoreDevice.iPhone.size.width + StoreDevice.iPhone.bezel * 2,
        height: StoreDevice.iPhone.size.height + StoreDevice.iPhone.bezel * 2
    )

    var body: some View {
        let size = banner.size
        Group {
            if banner == .header {
                header(size)
            } else {
                searchResults(size)
            }
        }
        .frame(width: size.width, height: size.height)
        .background { StoreBackground() }
        .clipped()
        .environment(\.colorScheme, .light)
    }

    private var appName: some View {
        HStack(spacing: 16) {
            Image("ClearFlow")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .clipShape(.rect(cornerRadius: 15, style: .continuous))
            Text("ClearFlow")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
        }
    }

    /// Wide and short: the words on the left, the phones on the right.
    /// The phones stand straight: Liquid Glass doesn't draw rotated.
    private func header(_ size: CGSize) -> some View {
        let centerScale = 0.76 * size.height / phoneSize.height
        let sideScale = centerScale * 0.84
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                appName
                Text("Your day,\nclear and calm")
                    .font(.system(size: 92, weight: .heavy, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Tasks, checklists, projects and a focus timer, with AI that plans for you privately on your iPhone.")
                    .font(.system(size: 32, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.white)
            .frame(width: size.width * 0.42, alignment: .leading)
            .padding(.leading, size.width * 0.07)

            Spacer(minLength: 0)

            HStack(alignment: .center, spacing: size.width * 0.02) {
                phone(left, scale: sideScale)
                    .offset(y: size.height * 0.06)
                phone(center, scale: centerScale)
                phone(right, scale: sideScale)
                    .offset(y: size.height * 0.06)
            }
            .padding(.trailing, size.width * 0.05)
        }
    }

    /// 3:2: the words across the top, three phones in a row running off
    /// the bottom edge.
    private func searchResults(_ size: CGSize) -> some View {
        let scale = 0.84 * size.height / phoneSize.height
        return VStack(spacing: 22) {
            Text("Your day, clear and calm")
                .font(.system(size: 96, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.top, 64)
            Text("Tasks, checklists and projects, with AI that plans for you privately on your iPhone.")
                .font(.system(size: 36, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
            HStack(alignment: .top, spacing: size.width * 0.04) {
                phone(left, scale: scale)
                    .padding(.top, 50)
                phone(center, scale: scale)
                phone(right, scale: scale)
                    .padding(.top, 50)
            }
            .padding(.top, 30)
        }
        // Runs off the bottom edge, so it's pinned to the top.
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func phone(_ screen: AnyView, scale: CGFloat) -> some View {
        let device = StoreDevice.iPhone
        return DeviceFrame(device: device, background: Color(uiColor: .systemBackground)) { screen }
            .scaleEffect(scale)
            .frame(width: (device.size.width + device.bezel * 2) * scale, height: (device.size.height + device.bezel * 2) * scale)
    }
}

// MARK: - Export

/// A page filling the screen, without the system's status bar and home
/// indicator: the page draws its own phone.
struct StorePageScreen: View {
    @State private var page: AnyView

    init(page: StorePage) {
        _page = State(initialValue: page.makeView())
    }

    var body: some View {
        page
            .ignoresSafeArea()
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
    }
}

/// Writes every page for every device to the app's Documents folder, in
/// `StoreScreenshots/<device>/<page>.png`, at the exact pixel size App
/// Store Connect asks for, plus the banners. Each page is drawn in its own
/// window of the device's size, so sizes bigger than the simulator's
/// screen (like iPad's or the unfolded Duo's) come out right too. Launch
/// with `-StoreExport YES`, wait for "Store screenshots written" in the
/// console, then copy the folder out of
/// `xcrun simctl get_app_container booted br.com.pedroschwarz.ClearFlow data`.
@MainActor
enum StoreExport {
    static var isRequested: Bool { UserDefaults.standard.bool(forKey: "StoreExport") }

    static func run() async {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        let root = URL.documentsDirectory.appending(path: "StoreScreenshots")
        try? FileManager.default.removeItem(at: root)
        // `-StoreDevice duoUnfolded` writes one size only.
        let only = UserDefaults.standard.string(forKey: "StoreDevice").flatMap(StoreDevice.init(rawValue:))
        for device in StoreDevice.allCases where only == nil || device == only {
            let folder = root.appending(path: device.folder)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            // On a folded iPhone Duo the system draws the screen as on the
            // device, with the tab bar and toolbars in the vertical bar on
            // its trailing edge, when its window fills the scene.
            var usesSystemBars = false
            if #available(iOS 27.1, *) {
                usesSystemBars = device.hasSideStatus
                    && scene.traitCollection.verticalBarEdge != .unspecified
                    && scene.effectiveGeometry.coordinateSpace.bounds.size == device.size
            }
            for page in StorePage.allCases {
                var snapshot: UIImage?
                if usesSystemBars {
                    let container = StoreSample.container()
                    snapshot = await image(
                        of: AnyView(page.screen(in: container).modelContainer(container).environment(\.storeDevice, device)),
                        size: device.size,
                        scale: device.scale,
                        sizeClass: device.sizeClass,
                        keepsSafeArea: true,
                        in: scene
                    )
                }
                await write(
                    page.makeView(for: device, snapshot: snapshot),
                    size: device.size,
                    scale: device.scale,
                    sizeClass: device.sizeClass,
                    to: folder.appending(path: "\(page.rawValue).png"),
                    in: scene
                )
            }
        }
        for banner in StoreBanner.allCases where only == nil {
            await write(
                banner.makeView(),
                size: banner.size,
                scale: 2,
                sizeClass: .compact,
                to: root.appending(path: banner.fileName),
                in: scene
            )
        }
        print("Store screenshots written to \(root.path())")
    }

    /// Draws `view` in a window of `size` and saves it as a PNG.
    private static func write(
        _ view: AnyView,
        size: CGSize,
        scale: CGFloat,
        sizeClass: UserInterfaceSizeClass,
        to file: URL,
        in scene: UIWindowScene
    ) async {
        let image = await image(of: view, size: size, scale: scale, sizeClass: sizeClass, in: scene)
        try? image.pngData()?.write(to: file)
    }

    /// Draws `view` in a window of `size`. With `keepsSafeArea`, the view
    /// keeps the system's safe area and bars.
    private static func image(
        of view: AnyView,
        size: CGSize,
        scale: CGFloat,
        sizeClass: UserInterfaceSizeClass,
        keepsSafeArea: Bool = false,
        in scene: UIWindowScene
    ) async -> UIImage {
        let controller = UIHostingController(rootView: keepsSafeArea ? view : AnyView(view.ignoresSafeArea()))
        if !keepsSafeArea {
            controller.safeAreaRegions = []
        }
        controller.traitOverrides.horizontalSizeClass = sizeClass == .regular ? .regular : .compact
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        // Lets queries load and the screen settle.
        try? await Task.sleep(for: .seconds(4))
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: false)
        }
        window.isHidden = true
        return image
    }
}

/// Shown while `StoreExport` runs.
struct StoreExportScreen: View {
    @State private var isDone = false

    var body: some View {
        Text(isDone ? "Store screenshots written" : "Writing store screenshots…")
            .task {
                await StoreExport.run()
                isDone = true
            }
    }
}

#Preview("Header", traits: .fixedLayout(width: 1920, height: 823)) { StoreBanner.header.makeView() }
#Preview("Search results", traits: .fixedLayout(width: 1920, height: 1280)) { StoreBanner.searchResults.makeView() }
#Preview("1 Home", traits: .fixedLayout(width: 440, height: 956)) { StorePage.home.makeView() }
#Preview("Home, iPad", traits: .fixedLayout(width: 1032, height: 1376)) { StorePage.home.makeView(for: .iPad) }
#Preview("Home, Duo unfolded", traits: .fixedLayout(width: 669, height: 951)) { StorePage.home.makeView(for: .duoUnfolded) }
#Preview("2 Task", traits: .fixedLayout(width: 440, height: 956)) { StorePage.task.makeView() }
#Preview("3 AI", traits: .fixedLayout(width: 440, height: 956)) { StorePage.ai.makeView() }
#Preview("4 Project", traits: .fixedLayout(width: 440, height: 956)) { StorePage.project.makeView() }
#Preview("5 Mind map", traits: .fixedLayout(width: 440, height: 956)) { StorePage.mindMap.makeView() }
#Preview("6 Focus", traits: .fixedLayout(width: 440, height: 956)) { StorePage.focus.makeView() }
#endif
