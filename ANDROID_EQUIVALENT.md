# ClearFlow — Android Equivalent Architecture

A reference guide mapping ClearFlow's iOS/SwiftUI stack to the equivalent **Jetpack Compose + Android** architecture.

---

## Framework Mapping Overview

| iOS / Apple Framework | Android / Jetpack Equivalent |
|---|---|
| SwiftUI | **Jetpack Compose** |
| SwiftData | **Room** (with KSP annotation processing) |
| CloudKit (iCloud sync) | **Firebase Firestore** or **Firebase Realtime Database** |
| App Groups (shared data) | **ContentProvider** or shared Room database path |
| StoreKit 2 | **Google Play Billing Library** (BillingClient) |
| WidgetKit | **Glance** (Jetpack Glance for App Widgets) |
| App Intents / Siri Shortcuts | **Google Assistant App Actions** + **Shortcuts API** |
| FoundationModels (Apple Intelligence) | **Gemini Nano on-device** (via ML Kit or AI Core) |
| LocalAuthentication (Face ID / Touch ID) | **BiometricPrompt** (AndroidX Biometric) |
| UserNotifications | **NotificationManager** + **WorkManager** (scheduled) |
| PhotosUI (PhotosPicker) | **Activity Result Contracts** (`PickVisualMedia`) |
| NavigationStack / NavigationSplitView | **Navigation Compose** (`NavHost`, `NavController`) |
| Observation framework (`@Observable`) | **ViewModel** + **StateFlow** / **MutableStateFlow** |
| `@Query` (SwiftData reactive) | **Room `Flow<List<T>>`** collected as Compose State |
| `@AppStorage` | **DataStore (Preferences)** |
| `@Environment` | **CompositionLocal** |
| Swift Concurrency (async/await) | **Kotlin Coroutines** (suspend, Flow, viewModelScope) |
| Localizable.xcstrings | **`res/values/strings.xml`** + `res/values-<locale>/` |
| watchOS companion app | **Wear OS** with **Compose for Wear OS** |

---

## Project Structure (Android Equivalent)

```
app/
├── src/main/java/com/clearflow/
│   ├── ClearFlowApp.kt                  # Application class, DI setup (Hilt)
│   ├── MainActivity.kt                  # Single Activity, setContent { AppNavGraph() }
│   │
│   ├── data/
│   │   ├── local/
│   │   │   ├── AppDatabase.kt           # Room @Database (≈ ModelContainerProvider)
│   │   │   ├── dao/
│   │   │   │   ├── TaskDao.kt           # Room @Dao (queries for TaskItem)
│   │   │   │   └── ChecklistDao.kt      # Room @Dao (queries for Checklist)
│   │   │   └── entity/
│   │   │       ├── TaskEntity.kt         # Room @Entity (≈ TaskItem @Model)
│   │   │       └── ChecklistEntity.kt    # Room @Entity (≈ Checklist @Model)
│   │   ├── repository/
│   │   │   └── TaskRepository.kt         # Abstraction over DAO + remote sync
│   │   └── datastore/
│   │       └── UserPreferences.kt        # Preferences DataStore (≈ @AppStorage)
│   │
│   ├── domain/
│   │   ├── model/
│   │   │   ├── TaskItem.kt              # Domain model (mapped from entity)
│   │   │   └── Checklist.kt
│   │   └── usecase/                     # Optional: encapsulate business logic
│   │       ├── ToggleTaskUseCase.kt
│   │       └── DeleteTaskUseCase.kt
│   │
│   ├── ui/
│   │   ├── navigation/
│   │   │   ├── AppNavGraph.kt           # NavHost + route definitions (≈ Route.swift)
│   │   │   └── Route.kt                # Sealed class routes
│   │   ├── theme/
│   │   │   ├── Theme.kt                # MaterialTheme colors, typography, shapes
│   │   │   ├── Color.kt
│   │   │   └── Type.kt
│   │   ├── screens/
│   │   │   ├── home/
│   │   │   │   ├── HomeScreen.kt        # ≈ HomeScreen.swift
│   │   │   │   └── HomeViewModel.kt     # ≈ HomeViewModel.swift
│   │   │   ├── savetask/
│   │   │   │   ├── SaveTaskScreen.kt    # ≈ SaveTaskScreen.swift
│   │   │   │   └── SaveTaskViewModel.kt
│   │   │   ├── taskdetail/
│   │   │   │   ├── TaskScreen.kt        # ≈ TaskScreen.swift
│   │   │   │   └── TaskDetailViewModel.kt
│   │   │   ├── settings/
│   │   │   │   └── SettingsScreen.kt    # ≈ SettingsScreen.swift
│   │   │   ├── splash/
│   │   │   │   └── SplashScreen.kt
│   │   │   ├── auth/
│   │   │   │   └── UnlockScreen.kt      # ≈ UnlockAppScreen.swift
│   │   │   └── onboarding/
│   │   │       └── TutorialScreen.kt    # ≈ TutorialScreen.swift
│   │   ├── components/
│   │   │   ├── calendar/
│   │   │   │   └── CalendarPager.kt     # ≈ CalendarPageView.swift (HorizontalPager)
│   │   │   ├── shared/
│   │   │   │   ├── AnimatedMeshGradient.kt
│   │   │   │   ├── ImagePicker.kt       # ≈ ImagePicker.swift (rememberLauncherForActivityResult)
│   │   │   │   └── ScreenBackground.kt
│   │   │   └── TaskListContent.kt       # ≈ TaskListContent.swift
│   │   └── sheets/
│   │       ├── SubscriptionSheet.kt
│   │       ├── AISuggestionSheet.kt
│   │       └── AISubtaskSheet.kt
│   │
│   ├── service/
│   │   ├── NotificationService.kt       # NotificationManager wrapper
│   │   ├── BiometricService.kt          # BiometricPrompt wrapper (≈ LocalAuthService)
│   │   ├── BillingService.kt            # Play Billing (≈ SubscriptionsService)
│   │   ├── AIChecklistService.kt        # Gemini Nano on-device
│   │   └── AISubtaskService.kt
│   │
│   └── di/
│       ├── AppModule.kt                 # Hilt @Module: database, DAOs, repos
│       └── ServiceModule.kt             # Hilt @Module: services, singletons
│
├── src/main/res/
│   ├── values/strings.xml               # ≈ Localizable.xcstrings
│   └── ...
│
widget/                                   # Separate module or same app
├── TaskWidgetReceiver.kt                 # GlanceAppWidgetReceiver
├── TodayTasksWidget.kt                   # GlanceAppWidget (≈ TodayTasksWidget)
├── TaskProgressWidget.kt                 # GlanceAppWidget (≈ TaskProgressWidget)
└── ui/
    ├── TodayTasksSmall.kt
    ├── TodayTasksMedium.kt
    └── TodayTasksLarge.kt

wearos/                                   # Wear OS module
├── WearMainActivity.kt
├── WearNavGraph.kt
├── screens/
│   ├── WatchTaskListScreen.kt
│   └── WatchTaskDetailScreen.kt
└── ...
```

---

## Detailed Pattern Mappings

### 1. Data Layer — SwiftData → Room

**iOS (SwiftData)**
```swift
@Model
final class TaskItem: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    @Attribute(.externalStorage) var images: [Data] = []
    @Relationship(deleteRule: .cascade, inverse: \Checklist.task)
    var checklistItems: [Checklist]? = []
}
```

**Android (Room)**
```kotlin
@Entity(tableName = "tasks")
data class TaskEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val title: String = "",
    val notes: String = "",
    val colorRed: Float = 0f,
    val colorGreen: Float = 0f,
    val colorBlue: Float = 0f,
    val colorAlpha: Float = 1f,
    val dueDate: Long = System.currentTimeMillis(),  // epoch millis
    val notify: Boolean = false,
    val completed: Boolean = false,
    val completedAt: Long? = null,
    val createdAt: Long = System.currentTimeMillis(),
)

// Images stored separately (Room cannot store large blobs inline)
@Entity(tableName = "task_images", foreignKeys = [
    ForeignKey(entity = TaskEntity::class, parentColumns = ["id"],
               childColumns = ["taskId"], onDelete = ForeignKey.CASCADE)
])
data class TaskImageEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val taskId: String,
    val filePath: String  // Store file path, not raw bytes
)

@Entity(tableName = "checklists", foreignKeys = [
    ForeignKey(entity = TaskEntity::class, parentColumns = ["id"],
               childColumns = ["taskId"], onDelete = ForeignKey.CASCADE)
])
data class ChecklistEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val taskId: String,
    val title: String = "",
    val order: Int = 0,
    val completed: Boolean = false,
    val completedAt: Long? = null,
    val createdAt: Long = System.currentTimeMillis(),
)
```

**Room DAO (replaces `@Query` and `ModelContext`)**
```kotlin
@Dao
interface TaskDao {
    // ≈ @Query(sort: \TaskItem.dueDate) in SwiftUI
    @Query("SELECT * FROM tasks ORDER BY dueDate ASC")
    fun getAllTasks(): Flow<List<TaskEntity>>

    @Query("SELECT * FROM tasks WHERE dueDate BETWEEN :start AND :end ORDER BY dueDate ASC")
    fun getTasksForDay(start: Long, end: Long): Flow<List<TaskEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insert(task: TaskEntity)          // ≈ modelContext.insert(task)

    @Update
    suspend fun update(task: TaskEntity)          // ≈ mutate + modelContext.save()

    @Delete
    suspend fun delete(task: TaskEntity)          // ≈ modelContext.delete(task)
}
```

**Room Database (≈ `ModelContainerProvider`)**
```kotlin
@Database(
    entities = [TaskEntity::class, ChecklistEntity::class, TaskImageEntity::class],
    version = 1,
    exportSchema = true
)
@TypeConverters(Converters::class)
abstract class AppDatabase : RoomDatabase() {
    abstract fun taskDao(): TaskDao
    abstract fun checklistDao(): ChecklistDao
}

// Provided via Hilt
@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {
    @Provides
    @Singleton
    fun provideDatabase(@ApplicationContext context: Context): AppDatabase =
        Room.databaseBuilder(context, AppDatabase::class.java, "clearflow.db")
            .build()

    @Provides
    fun provideTaskDao(db: AppDatabase): TaskDao = db.taskDao()
}
```

> **Key difference:** SwiftData's `@Attribute(.externalStorage)` auto-manages large blobs. On Android, store images/documents as files on disk and keep file paths in Room. Use the app's internal storage or `getExternalFilesDir()`.

---

### 2. State Management — `@Observable` → ViewModel + StateFlow

**iOS**
```swift
@MainActor
@Observable
final class HomeViewModel {
    var selectedDate: Date = .now
    var search: String = ""
    
    func filteredTasks(from tasks: [TaskItem]) -> [TaskItem] { ... }
    
    func toggleCompleteTask(task: TaskItem, context: ModelContext) {
        task.completed.toggle()
        try context.save()
    }
}
```

**Android**
```kotlin
@HiltViewModel
class HomeViewModel @Inject constructor(
    private val taskRepository: TaskRepository,
    private val notificationService: NotificationService,
) : ViewModel() {

    var selectedDate by mutableStateOf(LocalDate.now())
        private set

    var search by mutableStateOf("")

    // ≈ @Query — reactive Flow collected as Compose State
    val tasks: StateFlow<List<TaskItem>> = taskRepository
        .getTasksForDay(selectedDate)
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val filteredTasks: StateFlow<List<TaskItem>> = combine(tasks, snapshotFlow { search }) {
        taskList, query ->
        if (query.isBlank()) taskList
        else taskList.filter { it.title.contains(query, ignoreCase = true) }
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    fun selectDate(date: LocalDate) { selectedDate = date }

    fun toggleCompleteTask(task: TaskItem) {
        viewModelScope.launch {
            taskRepository.toggleComplete(task)  // ≈ modelContext.save()
        }
    }

    fun deleteTask(task: TaskItem) {
        viewModelScope.launch {
            notificationService.cancelTaskReminder(task.id)
            taskRepository.delete(task)
        }
    }
}
```

> **Key differences:**
> - iOS uses `@Observable` (Observation framework) — Compose uses `mutableStateOf` or `StateFlow`.
> - iOS passes `ModelContext` into functions. Android injects `Repository` via Hilt.
> - iOS `@Query` in views is equivalent to collecting a Room `Flow` as Compose State.

---

### 3. Navigation — NavigationStack → Navigation Compose

**iOS**
```swift
enum Route: Hashable {
    case saveTask(task: TaskItem?)
    case task(task: TaskItem)
    case settings
}

NavigationStack(path: $path) {
    HomeContent()
        .navigationDestination(for: Route.self) { route in
            switch route {
            case .saveTask(let task): SaveTaskScreen(task: task)
            case .task(let task): TaskScreen(task: task)
            case .settings: SettingsScreen()
            }
        }
}
```

**Android**
```kotlin
// Route.kt — sealed class (≈ Route enum)
sealed class Route(val route: String) {
    data object Home : Route("home")
    data class SaveTask(val taskId: String? = null) : Route("save_task?taskId={taskId}")
    data class TaskDetail(val taskId: String) : Route("task/{taskId}")
    data object Settings : Route("settings")
}

// AppNavGraph.kt
@Composable
fun AppNavGraph(navController: NavHostController = rememberNavController()) {
    NavHost(navController = navController, startDestination = "home") {
        composable("home") {
            HomeScreen(
                onTaskClick = { task -> navController.navigate("task/${task.id}") },
                onAddTask = { navController.navigate("save_task") },
                onSettings = { navController.navigate("settings") },
            )
        }
        composable(
            "task/{taskId}",
            arguments = listOf(navArgument("taskId") { type = NavType.StringType })
        ) { backStackEntry ->
            TaskScreen(taskId = backStackEntry.arguments?.getString("taskId") ?: "")
        }
        composable("save_task?taskId={taskId}") { backStackEntry ->
            SaveTaskScreen(taskId = backStackEntry.arguments?.getString("taskId"))
        }
        composable("settings") { SettingsScreen() }
    }
}
```

> **Adaptive layout (iPad → tablet):** iOS uses `NavigationSplitView` via `AdaptiveHomeScreen`. On Android, use `NavigationSuiteScaffold` from `material3-adaptive-navigation-suite` or a manual `windowSizeClass` check to switch between `NavigationBar` and `NavigationRail`/`PermanentNavigationDrawer`.

---

### 4. Dependency Injection — Singleton Pattern → Hilt

**iOS**
```swift
// Singleton services with init-time injection for testability
final class NotificationService {
    static let shared = NotificationService()
    private init() { }
}

class HomeViewModel {
    private let notificationService: NotificationService
    init(notificationService: NotificationService? = nil) {
        self.notificationService = notificationService ?? NotificationService.shared
    }
}
```

**Android (Hilt)**
```kotlin
// Hilt module
@Module
@InstallIn(SingletonComponent::class)
object ServiceModule {
    @Provides @Singleton
    fun provideNotificationService(@ApplicationContext ctx: Context): NotificationService =
        NotificationService(ctx)
}

// ViewModel — constructor injection
@HiltViewModel
class HomeViewModel @Inject constructor(
    private val notificationService: NotificationService,
    private val taskRepository: TaskRepository,
) : ViewModel() { ... }
```

---

### 5. Services

#### Biometric Auth — LocalAuthentication → BiometricPrompt

**iOS**
```swift
struct LocalAuthService {
    func authenticate() async throws -> Bool {
        let context = LAContext()
        return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, ...)
    }
}
```

**Android**
```kotlin
class BiometricService @Inject constructor() {
    fun authenticate(
        activity: FragmentActivity,
        onSuccess: () -> Unit,
        onError: (String) -> Unit,
    ) {
        val promptInfo = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Unlock ClearFlow")
            .setNegativeButtonText("Cancel")
            .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
            .build()

        val biometricPrompt = BiometricPrompt(activity, executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    onSuccess()
                }
                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    onError(errString.toString())
                }
            }
        )
        biometricPrompt.authenticate(promptInfo)
    }
}
```

#### Notifications — UNUserNotificationCenter → NotificationManager + WorkManager

**iOS**
```swift
let content = UNMutableNotificationContent()
content.title = "\(task.title) is due in 30 minutes"
let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
try await notificationCenter.add(UNNotificationRequest(...))
```

**Android**
```kotlin
class NotificationService @Inject constructor(
    @ApplicationContext private val context: Context,
) {
    private val manager = context.getSystemService(NotificationManager::class.java)

    fun scheduleTaskReminder(task: TaskItem) {
        val delay = task.dueDate.time - System.currentTimeMillis() - (30 * 60 * 1000)
        if (delay < 5 * 60 * 1000) return

        val workRequest = OneTimeWorkRequestBuilder<TaskReminderWorker>()
            .setInitialDelay(delay, TimeUnit.MILLISECONDS)
            .setInputData(workDataOf("taskId" to task.id, "taskTitle" to task.title))
            .addTag("task_reminder_${task.id}")
            .build()

        WorkManager.getInstance(context).enqueueUniqueWork(
            "reminder_${task.id}",
            ExistingWorkPolicy.REPLACE,
            workRequest,
        )
    }

    fun cancelTaskReminder(taskId: String) {
        WorkManager.getInstance(context).cancelUniqueWork("reminder_$taskId")
    }
}

// Worker that fires the notification
class TaskReminderWorker(ctx: Context, params: WorkerParameters) : Worker(ctx, params) {
    override fun doWork(): Result {
        val title = inputData.getString("taskTitle") ?: return Result.failure()
        // Build and show notification via NotificationCompat.Builder
        return Result.success()
    }
}
```

#### Subscriptions — StoreKit 2 → Google Play Billing

**iOS**
```swift
let products = try await Product.products(for: [premiumAnnualProductID])
for await result in Transaction.currentEntitlements { ... }
```

**Android**
```kotlin
class BillingService @Inject constructor(
    @ApplicationContext private val context: Context,
) {
    private val billingClient = BillingClient.newBuilder(context)
        .setListener { billingResult, purchases -> handlePurchases(purchases) }
        .enablePendingPurchases()
        .build()

    private val _isPremium = MutableStateFlow(false)
    val isPremium: StateFlow<Boolean> = _isPremium.asStateFlow()

    suspend fun querySubscriptions() {
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(listOf(
                QueryProductDetailsParams.Product.newBuilder()
                    .setProductId("premium_annual")
                    .setProductType(BillingClient.ProductType.SUBS)
                    .build()
            )).build()
        val (billingResult, productDetails) = billingClient.queryProductDetails(params)
        // ...
    }

    suspend fun checkEntitlements() {
        val params = QueryPurchasesParams.newBuilder()
            .setProductType(BillingClient.ProductType.SUBS)
            .build()
        val result = billingClient.queryPurchasesAsync(params)
        _isPremium.value = result.purchasesList.any {
            it.purchaseState == Purchase.PurchaseState.PURCHASED
        }
    }
}
```

---

### 6. Widgets — WidgetKit → Jetpack Glance

**iOS**
```swift
struct TodayTasksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayTasks", provider: Provider()) { entry in
            TodayTasksSmallView(entry: entry)
        }
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
```

**Android (Glance)**
```kotlin
class TodayTasksWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent {
            val tasks = getTodayTasks(context)  // Read from Room
            TodayTasksContent(tasks)
        }
    }
}

@Composable
private fun TodayTasksContent(tasks: List<TaskItem>) {
    LazyColumn {
        items(tasks) { task ->
            Row { Text(task.title) }
        }
    }
}

class TodayTasksWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = TodayTasksWidget()
}
```

---

### 7. AI Features — FoundationModels → Gemini Nano

**iOS**
```swift
let session = SystemLanguageModel.default.makeSession(instructions: "...")
let response = try await session.respond(to: prompt, generating: GeneratedTaskList.self)
```

**Android**
```kotlin
// Using Google AI Client SDK with Gemini Nano (on-device)
class AIChecklistService @Inject constructor() {
    private val generativeModel = GenerativeModel(
        modelName = "gemini-nano",
        generationConfig = generationConfig { responseMimeType = "application/json" }
    )

    suspend fun generateChecklist(taskTitle: String): List<String> {
        val prompt = "Generate a checklist for: $taskTitle"
        val response = generativeModel.generateContent(prompt)
        return parseChecklistFromJson(response.text ?: "")
    }
}
```

> **Note:** As of 2025, Gemini Nano on-device is available on select Pixel/Samsung devices via AICore. For broader reach, use the Gemini API (cloud) as a fallback.

---

### 8. App Lifecycle

**iOS**
```
App Launch → SplashScreen → Biometric Auth → AdaptiveHomeScreen
```

**Android**
```
MainActivity → SplashScreen (Compose) → BiometricPrompt → HomeScreen
       ↓ (WindowSizeClass)
  Compact → HomeScreen (BottomNav)
  Expanded → SplitHomeScreen (NavigationRail + detail pane)
```

```kotlin
@AndroidEntryPoint
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()  // AndroidX Splash Screen API
        super.onCreate(savedInstanceState)
        setContent {
            ClearFlowTheme {
                val windowSizeClass = calculateWindowSizeClass(this)
                AppNavGraph(windowSizeClass = windowSizeClass)
            }
        }
    }
}
```

---

### 9. UI Patterns

| iOS Pattern | Android Compose Equivalent |
|---|---|
| `List { ... }.listStyle(.plain)` | `LazyColumn { items(...) { ... } }` |
| `.listRowBackground(Color.clear)` | Remove default `Card` background or use transparent `Surface` |
| `.scrollIndicators(.hidden)` | `LazyColumn(modifier = Modifier.scrollbar(false))` — or just omit scrollbar |
| `.buttonStyle(.glass)` | Custom `@Composable` button with translucent `Surface` + blur (Liquid Glass isn't available; simulate with `Modifier.blur()` + alpha) |
| `NavigationSplitView` | `ListDetailPaneScaffold` from `material3-adaptive` |
| `ContentUnavailableView` | Custom empty state composable (no built-in equivalent) |
| `.sensoryFeedback(.impact)` | `view.performHapticFeedback(HapticFeedbackConstants.CONFIRM)` or `LocalHapticFeedback.current.performHapticFeedback(...)` |
| `.phaseAnimator` | `rememberInfiniteTransition()` |
| `withAnimation(.bouncy)` | `animateContentSize(spring(dampingRatio = 0.6f))` |
| `ColorPicker` | Custom composable or third-party library (no built-in `ColorPicker`) |
| `@AppStorage("key")` | `DataStore<Preferences>` collected as Compose State |
| `.sheet(isPresented:)` | `ModalBottomSheet` or `Dialog` composable |
| `.swipeActions(edge:)` | `SwipeToDismissBox` (Material 3) |
| `.task { }` | `LaunchedEffect(Unit) { ... }` |
| `Task { await ... }` | `viewModelScope.launch { ... }` |

---

### 10. Key Gradle Dependencies

```kotlin
// build.gradle.kts (app)
dependencies {
    // Compose
    implementation(platform("androidx.compose:compose-bom:2025.05.00"))
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material3.adaptive:adaptive")
    implementation("androidx.compose.material3.adaptive:adaptive-layout")
    implementation("androidx.compose.material3.adaptive:adaptive-navigation")

    // Navigation
    implementation("androidx.navigation:navigation-compose:2.8.0")

    // ViewModel + Lifecycle
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.0")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.0")

    // Room (≈ SwiftData)
    implementation("androidx.room:room-runtime:2.7.0")
    implementation("androidx.room:room-ktx:2.7.0")
    ksp("androidx.room:room-compiler:2.7.0")

    // DataStore (≈ @AppStorage)
    implementation("androidx.datastore:datastore-preferences:1.1.0")

    // Hilt (DI — replaces singleton pattern)
    implementation("com.google.dagger:hilt-android:2.51")
    ksp("com.google.dagger:hilt-compiler:2.51")
    implementation("androidx.hilt:hilt-navigation-compose:1.2.0")

    // WorkManager (≈ scheduled UNNotification)
    implementation("androidx.work:work-runtime-ktx:2.10.0")

    // Biometric (≈ LocalAuthentication)
    implementation("androidx.biometric:biometric:1.2.0-alpha05")

    // Google Play Billing (≈ StoreKit 2)
    implementation("com.android.billingclient:billing-ktx:7.0.0")

    // Glance (≈ WidgetKit)
    implementation("androidx.glance:glance-appwidget:1.1.0")
    implementation("androidx.glance:glance-material3:1.1.0")

    // Coil (image loading — no iOS equivalent needed, UIImage handles it)
    implementation("io.coil-kt:coil-compose:2.7.0")

    // Splash Screen
    implementation("androidx.core:core-splashscreen:1.0.1")
}
```

---

## Summary: Key Architectural Differences

| Concern | iOS (ClearFlow) | Android Equivalent |
|---|---|---|
| **Reactivity** | `@Observable` auto-tracks property access in SwiftUI views | `mutableStateOf` / `StateFlow` — explicit collection in composables |
| **Persistence** | SwiftData — declare `@Model`, get ORM + change tracking for free | Room — write `@Entity`, `@Dao`, manual SQL queries, `Flow` for reactivity |
| **Cloud Sync** | CloudKit `.automatic` — one line of config | Firebase Firestore or custom backend — explicit sync logic required |
| **DI** | Manual singleton + optional init injection | Hilt — annotation-driven, compile-time validated |
| **Widgets** | WidgetKit timeline provider model | Glance — Compose-based, uses `provideContent` |
| **Large data** | `@Attribute(.externalStorage)` auto-externalizes | Store files on disk, keep paths in Room |
| **On-device AI** | FoundationModels with `@Generable` structured output | Gemini Nano via AICore (limited device support) |
| **Adaptive layout** | `horizontalSizeClass` + `NavigationSplitView` | `WindowSizeClass` + `ListDetailPaneScaffold` / `NavigationSuiteScaffold` |
