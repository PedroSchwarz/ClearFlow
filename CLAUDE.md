# ClearFlow — Project Guide

## Overview

ClearFlow is a minimalist task tracker built with **SwiftUI** and **SwiftData**, targeting **iOS**, **iPadOS**, and **watchOS**. It uses iCloud sync via CloudKit, biometric authentication, local notifications, StoreKit 2 for subscriptions, App Intents for Siri/Shortcuts integration, WidgetKit for Home Screen widgets, and Apple Intelligence (FoundationModels) for AI-powered task suggestions.

---

## Targets

| Target | Platform | Description |
|--------|----------|-------------|
| **ClearFlow** | iOS / iPadOS | Main app |
| **ClearFlowWidget** | iOS | Home Screen & Lock Screen widgets |
| **ClearFlowWatch Watch App** | watchOS | Companion watch app |

All targets share data through an App Group (`group.br.com.pedroschwarz.ClearFlow`) and CloudKit sync via a shared `ModelContainerProvider`.

---

## Project Structure

```
ClearFlow/                          # iOS / iPadOS main app
├── ClearFlowApp.swift              # App entry point, ModelContainer setup, auth flow
├── Info.plist
├── ClearFlow.entitlements
├── ClearFlow.storekit              # StoreKit configuration file
│
├── Models/
│   ├── TaskItem.swift              # Primary SwiftData model
│   ├── Checklist.swift             # Child model (cascade relationship)
│   └── Route.swift                 # Navigation route enum
│
├── ViewModels/
│   ├── AppViewModel.swift          # Root-level auth state
│   ├── HomeViewModel.swift         # Task list filtering, grouping, actions
│   ├── SaveTaskViewModel.swift     # Create/edit task form state
│   └── TaskDetailViewModel.swift   # Task detail actions (toggle, duplicate, checklist)
│
├── Screens/
│   ├── AdaptiveHomeScreen.swift    # Size-class switch: compact → HomeScreen, regular → SplitHomeScreen
│   ├── HomeScreen.swift            # Main task list with calendar, search, progress (compact)
│   ├── SplitHomeScreen.swift       # NavigationSplitView for iPad (regular)
│   ├── SaveTaskScreen.swift        # Create/edit task form
│   ├── TaskScreen.swift            # Task detail view with checklist management
│   ├── SettingsScreen.swift        # Subscription management, app info
│   ├── TutorialScreen.swift        # Onboarding tutorial pages
│   ├── SplashScreen.swift          # Animated loading screen
│   └── UnlockAppScreen.swift       # Biometric unlock prompt
│
├── Components/
│   ├── Calendar/
│   │   └── CalendarPageView.swift  # Horizontal paging week calendar
│   ├── Shared/
│   │   ├── ScreenBackground.swift  # Animated gradient background wrapper
│   │   ├── AnimatedMeshGradient.swift
│   │   ├── ImagePicker.swift       # Single & multi PhotosPicker wrappers
│   │   ├── ImagePreview.swift      # Thumbnail image component
│   │   └── FullScreenImageCarousel.swift  # Zoomable full-screen image viewer
│   └── TaskListContent.swift       # Shared task list body (used by HomeScreen & SplitHomeScreen)
│
├── Services/
│   ├── LocalAuthService.swift      # Face ID / Touch ID via LAContext
│   ├── NotificationService.swift   # UNUserNotificationCenter singleton
│   ├── SubscriptionsService.swift  # StoreKit 2 subscription management
│   ├── AIChecklistService.swift    # Apple Intelligence checklist generation
│   └── AISubtaskService.swift      # Apple Intelligence subtask breakdown
│
├── Intents/
│   ├── AddTaskIntent.swift         # Siri/Shortcuts: "Add a task"
│   ├── ToggleTaskIntent.swift      # Siri/Shortcuts: toggle task completion
│   ├── ShowTodayTasksIntent.swift  # Siri/Shortcuts: show today's tasks
│   └── ClearFlowShortcuts.swift    # AppShortcutsProvider with phrases
│
├── Sheets/
│   ├── SubscriptionsSheet.swift    # Premium purchase flow
│   ├── AISuggestionSheet.swift     # AI task generation from a user goal
│   └── AISubtaskSheet.swift        # AI subtask breakdown for an existing task
│
├── Shared/
│   └── ModelContainerProvider.swift # Shared SwiftData container (App Group + CloudKit)
│
├── Extensions/
│   ├── View+Extensions.swift       # Conditional view modifier (.if)
│   ├── Color+Extensions.swift      # Hex init/conversion (#if canImport(UIKit) for watchOS)
│   └── UIImage+Extensions.swift    # Image compression (CGContext-based)
│
└── Resources/
    ├── Assets.xcassets
    ├── ClearFlow.icon
    ├── Localizable.xcstrings
    └── InfoPlist.strings/

ClearFlowWidget/                    # Widget extension
├── ClearFlowWidgetBundle.swift     # Widget bundle entry point
├── TodayTasksWidget.swift          # Today's tasks widget (small/medium/large)
├── TaskProgressWidget.swift        # Task progress widget (accessory/circular)
├── Models/
│   └── TaskSnapshot.swift          # Lightweight model for widget timeline entries
└── Views/
    ├── TodayTasksSmallView.swift
    ├── TodayTasksMediumView.swift
    ├── TodayTasksLargeView.swift
    └── AccessoryViews.swift        # Lock Screen accessory widget views

ClearFlowWatch Watch App/           # watchOS companion app
├── Clear_Flow_WatchApp.swift       # Watch app entry point
├── Models/
│   └── WatchRoute.swift            # Watch navigation route enum
├── ViewModels/
│   ├── WatchTaskListViewModel.swift    # Task list filtering, grouping, actions
│   └── WatchTaskDetailViewModel.swift  # Task detail actions (toggle, checklist)
├── Screens/
│   ├── WatchTaskListScreen.swift   # Main task list with search, grouped by date
│   └── WatchTaskDetailScreen.swift # Task detail with images, documents, checklist
├── Components/
│   └── WatchTaskRow.swift          # Reusable task row component
└── Resources/
    ├── Assets.xcassets
    └── ClearFlow.icon
```

---

## Architecture Patterns

### State Management

- **`@Observable`** (Observation framework) for ViewModels and services — not Combine
- **`@State private var`** for local view state
- **`@Bindable`** for referencing `@Observable` objects that need two-way bindings
- **`@Environment(\.modelContext)`** for SwiftData context access in views
- **`@Query`** for declarative, auto-updating SwiftData fetches directly in views

### Navigation

- **`NavigationStack`** with a typed **`NavigationPath`** and a `Route` enum
- All navigation destinations defined via `.navigationDestination(for: Route.self)`
- Route enum cases: `.saveTask(task:)`, `.task(task:)`, `.settings`
- iPad uses **`NavigationSplitView`** via `SplitHomeScreen`
- `AdaptiveHomeScreen` switches between compact and regular layouts based on `horizontalSizeClass`
- watchOS uses its own `WatchRoute` enum with `NavigationStack`

### Service Pattern

- Singleton services with `static let shared` for app-wide concerns
- **`NotificationService`** — singleton, final class
- **`SubscriptionsService`** — singleton, `@Observable` final class (allows `@Bindable` in views)
- **`LocalAuthService`** — lightweight struct (no shared state needed)
- **`AIChecklistService`** — singleton, uses FoundationModels for checklist generation
- **`AISubtaskService`** — singleton, uses FoundationModels for subtask breakdown

### ViewModel Pattern

- **`@MainActor @Observable final class`** — no `ObservableObject`/`@Published`
- ViewModels: `AppViewModel`, `HomeViewModel`, `SaveTaskViewModel`, `TaskDetailViewModel`
- watchOS ViewModels: `WatchTaskListViewModel`, `WatchTaskDetailViewModel`
- Services injected via `init` with default fallback to `.shared` (testable)
- Actions that mutate SwiftData accept `ModelContext` as a parameter

---

## SwiftData Usage

### Schema & Container

```swift
// ModelContainerProvider.swift — shared across all targets
let schema = Schema([TaskItem.self, Checklist.self])
let config = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    groupContainer: .identifier("group.br.com.pedroschwarz.ClearFlow"),
    cloudKitDatabase: .automatic
)
return try ModelContainer(for: schema, configurations: [config])
```

- Shared via `ModelContainerProvider.makeContainer()` across iOS app, widgets, and watchOS
- App Group enables data sharing between targets
- CloudKit sync enabled with `.automatic` — no manual CloudKit code

### Model Design

```swift
@Model
final class TaskItem: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    // ... all stored properties have defaults
    @Attribute(.externalStorage) var images: [Data] = []
    @Attribute(.externalStorage) var documents: [Data] = []
    var documentNames: [String] = []
    @Relationship(deleteRule: .cascade, inverse: \Checklist.task)
    var checklistItems: [Checklist]? = []
}
```

**Key conventions:**
- All properties have **default values** (required for CloudKit compatibility)
- `@Attribute(.externalStorage)` for large binary data (images, documents)
- `@Relationship(deleteRule: .cascade, inverse:)` for parent-child relationships
- Optional arrays (`[Checklist]?`) for relationships — access via computed `notNullChecklist`
- **Color stored as RGBA doubles** (`colorRed`, `colorGreen`, `colorBlue`, `colorAlpha`) with a computed `color: Color` property — SwiftData cannot store `Color` directly
- Color setter uses `#if canImport(UIKit)` for watchOS compatibility
- Models are `final class` — required by `@Model`

### CRUD Operations

```swift
// Create
let taskItem = TaskItem(title: title, notes: notes, ...)
modelContext.insert(taskItem)
try modelContext.save()

// Update — mutate properties directly (SwiftData tracks changes)
task.title = newTitle
try modelContext.save()

// Delete
modelContext.delete(task)
try modelContext.save()

// Query — declarative in views
@Query(sort: \TaskItem.dueDate, order: .forward) private var tasks: [TaskItem]
```

- Always call `modelContext.save()` explicitly after mutations
- Child objects must be inserted individually AND linked to parent
- For updates with children, diff old vs new items and insert/delete accordingly

---

## AI Features (Apple Intelligence)

Uses the **FoundationModels** framework with `SystemLanguageModel.default` (on-device).

### Generable Types (defined in `AISuggestionSheet.swift`)

- `GeneratedTask` — title, notes, checklist items
- `GeneratedTaskList` — list of 1–5 generated tasks
- `GeneratedChecklistItem` — single actionable checklist step
- `GeneratedChecklist` — list of 2–10 checklist items
- `GeneratedSubtask` / `GeneratedSubtaskList` — subtask breakdown

### AI Features

| Feature | Service | Sheet | Description |
|---------|---------|-------|-------------|
| Task suggestions | Inline in `AISuggestionSheet` | `AISuggestionSheet` | Generate tasks from a user goal |
| Checklist generation | `AIChecklistService` | Used in `SaveTaskScreen` | Auto-generate checklist for a task |
| Subtask breakdown | `AISubtaskService` | `AISubtaskSheet` | Break a task into independent subtasks |

### Key Implementation Details

- Availability checked via `SystemLanguageModel.default.availability`
- Uses `@Generable` and `@Guide` macros for structured generation
- Retry logic (2 attempts) for task suggestion generation
- System instructions tuned for concrete, actionable output from the on-device model

---

## App Intents & Shortcuts

Uses **AppIntents** framework for Siri and Shortcuts integration.

| Intent | Description |
|--------|-------------|
| `AddTaskIntent` | Create a new task with title and optional due date |
| `ToggleTaskIntent` | Toggle a task's completion status |
| `ShowTodayTasksIntent` | Open the app showing today's tasks |

`ClearFlowShortcuts` provides `AppShortcutsProvider` with natural language phrases.

---

## Widgets (WidgetKit)

| Widget | Sizes | Description |
|--------|-------|-------------|
| `TodayTasksWidget` | Small, Medium, Large | Shows today's tasks with completion status |
| `TaskProgressWidget` | Accessory Circular, Accessory Rectangular | Lock Screen / StandBy progress indicators |

Widgets use `TaskSnapshot` as a lightweight model for timeline entries, reading from the shared `ModelContainerProvider`.

---

## watchOS Companion App

The watch app provides:
- **Task list** — all tasks grouped by date, with search and swipe-to-complete
- **Task detail** — full detail view with images, documents, checklist, and completion toggle
- **Read-only data** — synced via CloudKit, no task creation on watch

Architecture follows the same MVVM pattern as the iOS app with `WatchTaskListViewModel` and `WatchTaskDetailViewModel`.

---

## UI/UX Design Principles

### Minimalist & Clean

- **Plain list style** everywhere: `.listStyle(.plain)`
- **Hidden scroll indicators**: `.scrollIndicators(.hidden)`
- **Transparent list row backgrounds**: `.listRowBackground(Color.clear)` and `.listRowSeparator(.hidden)`
- **Hidden form backgrounds**: `.scrollContentBackground(.hidden)` on Forms
- Content sits on the animated `ScreenBackground` — not on system chrome (iOS only)

### Animated Backgrounds

Every iOS screen is wrapped in `ScreenBackground { ... }` which renders animated, blurred gradient circles that float subtly. This is the signature visual element. Not used on watchOS.

### Typography Hierarchy

- **`.largeTitle.bold()`** for task titles on detail screens
- **`.title2`** for section headers within forms/lists
- **`.headline`** for task list item titles
- **`.subheadline`** + `.secondary` for descriptions
- **`.callout`** for metadata (times, prices)
- **`.caption`** for fine print

### Button Styles

- **`.buttonStyle(.glass)`** as the primary style throughout the iOS app
- **`.buttonStyle(.glassProminent)`** for the main CTA (subscribe button)
- **`.buttonBorderShape(.circle)`** for icon-only buttons
- **`.buttonStyle(.plain)`** for list row tap targets

### Animations & Feedback

- **`.sensoryFeedback(.impact, trigger:)`** on calendar date selection
- **`UIImpactFeedbackGenerator`** for button presses (unlock, purchase)
- **`.contentTransition(.symbolEffect(.replace))`** for SF Symbol state changes
- **`.phaseAnimator([false, true])`** for continuous ambient animations (backgrounds)
- **`withAnimation(.bouncy)`** for list content transitions
- **`.transition(.opacity)`** and `.transition(.move(edge:).combined(with: .opacity))` for appearing/disappearing content

### Swipe Actions

- **Leading swipe**: toggle complete (green checkmark / orange xmark) + edit (blue pencil)
- **Trailing swipe**: delete (system default)
- Pattern used consistently on both tasks and checklist items (iOS and watchOS)

### Color System

- Custom named colors from asset catalog: `.app`, `.sky`, `.sunset`, `.career`, `.places`, `.goods`, `.financial`
- User-assignable task color via `ColorPicker`
- Status colors: `.green` for completed, `.orange` for undo, `.blue` for edit, `.red` for delete
- Calendar day indicators color-coded by completion rate (green → blue → orange → red)

### Empty States

- **`ContentUnavailableView`** with icon, description, and action button
- Contextual messaging: "All clear for today" vs "All clear for {date}"

### Premium Gating

- Free tier: 10 tasks/day, 5 checklist items, no images, no calendar, no search, no duplication
- Premium features conditionally shown/hidden — no disabled-looking UI; sections simply don't appear or show "Unlock with Premium" links
- `subscriptionService.isPremium` checked inline in views via `@Bindable`

---

## Async Patterns

- **`async/await`** throughout — no Combine, no completion handlers in app code
- **`.task { }`** view modifier for async work on appear
- **`Task { await ... }`** for fire-and-forget async from sync contexts
- **`withTaskGroup`** for concurrent image compression
- **`Task.detached`** for off-main-thread work (image compression)
- **`withCheckedThrowingContinuation`** to bridge callback APIs (LocalAuthentication)
- **`defer { }`** for cleanup in async functions (resetting loading states)

---

## Localization

- Uses **`Localizable.xcstrings`** (String Catalogs)
- Some strings use `String(localized:defaultValue:)` for explicit keys
- `InfoPlist.strings` for system permission descriptions

---

## Key Implementation Details

### Image Handling

- Images stored as `[Data]` with `@Attribute(.externalStorage)`
- Compression via `CGContext` + `CGImageDestination` (thread-safe, no UIKit dependency)
- Default: max 800px dimension, 0.75 JPEG quality
- Multi-image picker with concurrent compression via `withTaskGroup`

### Document Handling

- Documents stored as `[Data]` with `@Attribute(.externalStorage)`
- Document names stored in parallel `[String]` array
- Previewed via QuickLook on iOS, displayed as list on watchOS

### Notifications

- Smart scheduling: 30min before if >30min away, 5min before if 5-29min away, none if <5min
- Cancelled on task completion, rescheduled on un-complete
- Cancelled and rescheduled on task edit

### Calendar Component

- Infinite horizontal paging with `ScrollView(.horizontal)` + `.scrollTargetBehavior(.paging)`
- Weeks loaded lazily — buffer of 2 weeks in each direction, expanded on scroll
- `@Observable` ViewModel manages week data and pagination
- Monday-anchored weeks regardless of locale `firstWeekday`

### App Lifecycle

```
App Launch → SplashScreen (1s delay) → Biometric Auth → AdaptiveHomeScreen
                                     ↘ Failure → UnlockAppScreen

AdaptiveHomeScreen → compact → HomeScreen
                   → regular → SplitHomeScreen (iPad)
```

First launch shows `TutorialScreen` onboarding.

---

## Code Style

- **Naming**: PascalCase for types, camelCase for properties/methods
- **File naming**: matches the primary type (e.g., `TaskItem.swift`, `HomeScreen.swift`)
- **Screen suffix**: `Screen` for full-page views, `Sheet` for presented sheets
- **MARK comments**: `// MARK: Section Name` to organize methods within files
- **4-space indentation**
- **`#Preview` macros** at the bottom of every view file
- **`private` by default** for state and helper methods
- **No Combine** — use Swift concurrency (`async`/`await`)
- **Avoid force unwrapping** — use `guard let`, `if let`, or defaults
- **Minimal external dependencies** — only system frameworks (SwiftUI, SwiftData, StoreKit, LocalAuthentication, PhotosUI, UserNotifications, AppIntents, WidgetKit, FoundationModels)
