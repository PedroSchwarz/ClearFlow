# ClearFlow — Project Guide

## Overview

ClearFlow is a minimalist iOS task tracker built with **SwiftUI** and **SwiftData**, targeting a clean, elegant user experience. It uses iCloud sync via CloudKit, biometric authentication, local notifications, and StoreKit 2 for subscriptions.

---

## Project Structure

```
ClearFlow/
├── ClearFlowApp.swift            # App entry point, ModelContainer setup, auth flow
├── Info.plist
├── ClearFlow.entitlements
├── ClearFlow.storekit            # StoreKit configuration file
│
├── Models/
│   ├── TaskItem.swift            # Primary SwiftData model
│   └── Checklist.swift           # Child model (cascade relationship)
│
├── ViewModels/
│   └── AppViewModel.swift        # Root-level auth state via @Observable
│
├── Screens/
│   ├── HomeScreen.swift          # Main task list with calendar, search, progress
│   ├── SaveTaskScreen.swift      # Create/edit task form
│   ├── TaskScreen.swift          # Task detail view with checklist management
│   ├── SettingsScreen.swift      # Subscription management, app info
│   ├── SplashScreen.swift        # Animated loading screen
│   └── UnlockAppScreen.swift     # Biometric unlock prompt
│
├── Components/
│   ├── Calendar/
│   │   └── CalendarPageView.swift  # Horizontal paging week calendar
│   └── Shared/
│       ├── ScreenBackground.swift  # Animated gradient background wrapper
│       ├── AnimatedMeshGradient.swift
│       ├── ImagePicker.swift       # Single & multi PhotosPicker wrappers
│       ├── ImagePreview.swift      # Thumbnail image component
│       └── FullScreenImageCarousel.swift  # Zoomable full-screen image viewer
│
├── Services/
│   ├── LocalAuthService.swift      # Face ID / Touch ID via LAContext
│   ├── NotificationService.swift   # UNUserNotificationCenter singleton
│   └── SubscriptionsService.swift  # StoreKit 2 subscription management
│
├── Sheets/
│   └── SubscriptionsSheet.swift    # Premium purchase flow
│
├── Extensions/
│   ├── View+Extensions.swift       # Conditional view modifier (.if)
│   ├── Color+Extensions.swift      # Hex init/conversion
│   └── UIImage+Extensions.swift    # Image compression (CGContext-based)
│
└── Resources/
    ├── Assets.xcassets
    ├── ClearFlow.icon
    ├── Localizable.xcstrings
    └── InfoPlist.strings/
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

### Service Pattern

- Singleton services with `static let shared` for app-wide concerns
- **`NotificationService`** — singleton, final class
- **`SubscriptionsService`** — singleton, `@Observable` final class (allows `@Bindable` in views)
- **`LocalAuthService`** — lightweight struct (no shared state needed)

### ViewModel Pattern

- Thin ViewModels: only `AppViewModel` exists; most screens drive state directly from `@Query` and `@State`
- `@Observable final class` — no `ObservableObject`/`@Published`
- `@MainActor` on async methods that mutate UI state

---

## SwiftData Usage

### Schema & Container

```swift
let schema = Schema([TaskItem.self, Checklist.self])
let modelConfiguration = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    cloudKitDatabase: .automatic    // iCloud sync
)
let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
container.mainContext.autosaveEnabled = true
```

- Container created as a computed property in the `App` struct, injected via `.modelContainer()`
- CloudKit sync enabled with `.automatic` — no manual CloudKit code

### Model Design

```swift
@Model
final class TaskItem: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    // ... all stored properties have defaults
    @Attribute(.externalStorage) var images: [Data] = []
    @Relationship(deleteRule: .cascade, inverse: \Checklist.task)
    var checklistItems: [Checklist]? = []
}
```

**Key conventions:**
- All properties have **default values** (required for CloudKit compatibility)
- `@Attribute(.externalStorage)` for large binary data (images)
- `@Relationship(deleteRule: .cascade, inverse:)` for parent-child relationships
- Optional arrays (`[Checklist]?`) for relationships — access via computed `notNullChecklist`
- **Color stored as RGBA doubles** (`colorRed`, `colorGreen`, `colorBlue`, `colorAlpha`) with a computed `color: Color` property — SwiftData cannot store `Color` directly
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

## UI/UX Design Principles

### Minimalist & Clean

- **Plain list style** everywhere: `.listStyle(.plain)`
- **Hidden scroll indicators**: `.scrollIndicators(.hidden)`
- **Transparent list row backgrounds**: `.listRowBackground(Color.clear)` and `.listRowSeparator(.hidden)`
- **Hidden form backgrounds**: `.scrollContentBackground(.hidden)` on Forms
- Content sits on the animated `ScreenBackground` — not on system chrome

### Animated Backgrounds

Every screen is wrapped in `ScreenBackground { ... }` which renders animated, blurred gradient circles that float subtly. This is the signature visual element.

### Typography Hierarchy

- **`.largeTitle.bold()`** for task titles on detail screens
- **`.title2`** for section headers within forms/lists
- **`.headline`** for task list item titles
- **`.subheadline`** + `.secondary` for descriptions
- **`.callout`** for metadata (times, prices)
- **`.caption`** / `.caption2` for fine print

### Button Styles

- **`.buttonStyle(.glass)`** as the primary style throughout the app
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
- Pattern used consistently on both tasks and checklist items

### Color System

- Custom named colors from asset catalog: `.app`, `.sky`, `.sunset`, `.career`, `.places`, `.goods`, `.financial`
- User-assignable task color via `ColorPicker`
- Status colors: `.green` for completed, `.orange` for undo, `.blue` for edit, `.red` for delete
- Calendar day indicators color-coded by completion rate (green → blue → orange → red)

### Empty States

- **`ContentUnavailableView`** with icon, description, and action button
- Contextual messaging: "All clear for today" vs "All clear for {date}"

### Premium Gating

- Free tier: 5 tasks/day, 5 checklist items, no images, no calendar, no search, no duplication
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
App Launch → SplashScreen (1s delay) → Biometric Auth → HomeScreen
                                     ↘ Failure → UnlockAppScreen
```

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
- **Minimal external dependencies** — only system frameworks (SwiftUI, SwiftData, StoreKit, LocalAuthentication, PhotosUI, UserNotifications)
