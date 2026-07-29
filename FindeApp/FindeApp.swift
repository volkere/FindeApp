import SwiftData
import SwiftUI

@main
struct FindeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: StoredItem.self)
    }
}
