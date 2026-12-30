#if !canImport(AppKit)
import Foundation
import Synchronization

/// A file-backed document that an application can open, edit and save.
///
/// - Note: Pending in AtomicKit: Stores document metadata and window references. Document I/O and lifecycle management are pending.
@MainActor
open class NSDocument: NSObject {
    /// The kind of change recorded for a document.
    public enum ChangeType: UInt, Sendable {
        /// An edit was made.
        case changeDone = 0
        /// Outstanding edits were cleared.
        case changeCleared = 2
    }

    /// The reason a document is being saved.
    public enum SaveOperationType: UInt, Sendable {
        /// Saves to the current location.
        case saveOperation = 0
        /// Saves and adopts a different location.
        case saveAsOperation = 1
        /// Saves a copy.
        case saveToOperation = 2
        /// Automatically writes to a separate location.
        case autosaveElsewhereOperation = 3
        /// Automatically writes to the current location.
        case autosaveInPlaceOperation = 4
        /// Automatically saves the document as a draft.
        case autosaveAsOperation = 5
    }

    private let pendingFileURL = Mutex<URL?>(nil)

    /// The location of the document file.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open nonisolated var fileURL: URL? {
        get {
            AtomicKitPending.note("NSDocument.fileURL")
            return pendingFileURL.withLock { $0 }
        }
        set {
            AtomicKitPending.note("NSDocument.fileURL")
            pendingFileURL.withLock { $0 = newValue }
        }
    }

    private let pendingFileType = Mutex<String?>(nil)

    /// The file type of the document.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open nonisolated var fileType: String? {
        get {
            AtomicKitPending.note("NSDocument.fileType")
            return pendingFileType.withLock { $0 }
        }
        set {
            AtomicKitPending.note("NSDocument.fileType")
            pendingFileType.withLock { $0 = newValue }
        }
    }

    private let pendingFileModificationDate = Mutex<Date?>(nil)

    /// The last known modification date of the document file.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open nonisolated var fileModificationDate: Date? {
        get {
            AtomicKitPending.note("NSDocument.fileModificationDate")
            return pendingFileModificationDate.withLock { $0 }
        }
        set {
            AtomicKitPending.note("NSDocument.fileModificationDate")
            pendingFileModificationDate.withLock { $0 = newValue }
        }
    }

    private var pendingDisplayName: String!

    /// The name shown to the user.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var displayName: String! {
        get {
            AtomicKitPending.note("NSDocument.displayName")
            return pendingDisplayName
        }
        set {
            AtomicKitPending.note("NSDocument.displayName")
            pendingDisplayName = newValue
        }
    }

    /// Indicates whether documents of this class autosave at their original location.
    ///
    /// - Note: Pending in AtomicKit: Returns false.
    open nonisolated class var autosavesInPlace: Bool {
        AtomicKitPending.note("NSDocument.autosavesInPlace")
        return false
    }

    /// The file type used for autosaving.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open nonisolated var autosavingFileType: String? {
        AtomicKitPending.note("NSDocument.autosavingFileType")
        return nil
    }

    /// Indicates whether edits are waiting to be autosaved.
    ///
    /// - Note: Pending in AtomicKit: Returns false.
    open var hasUnautosavedChanges: Bool {
        AtomicKitPending.note("NSDocument.hasUnautosavedChanges")
        return false
    }

    /// Indicates whether the document has unsaved edits.
    ///
    /// - Note: Pending in AtomicKit: Returns false.
    open var isDocumentEdited: Bool {
        AtomicKitPending.note("NSDocument.isDocumentEdited")
        return false
    }

    /// The controllers attached to this document.
    ///
    /// - Note: Pending in AtomicKit: Returns the stored controllers.
    open var windowControllers: [NSWindowController] {
        AtomicKitPending.note("NSDocument.windowControllers")
        return pendingWindowControllers
    }

    private var pendingWindowControllers: [NSWindowController] = []

    /// Creates an empty document.
    ///
    /// - Note: Pending in AtomicKit: Initializes an empty document configuration.
    public override init() {
        AtomicKitPending.note("NSDocument.init()")
        super.init()
    }

    /// Attaches a window controller to the document.
    ///
    /// - Note: Pending in AtomicKit: Keeps the controller in the window controllers list.
    open func addWindowController(_ windowController: NSWindowController) {
        AtomicKitPending.note("NSDocument.addWindowController(_:)")
        pendingWindowControllers.append(windowController)
    }

    /// Creates the controllers used to present the document.
    ///
    /// - Note: Pending in AtomicKit: Requires window creation by the document subsystem.
    open func makeWindowControllers() {
        AtomicKitPending.note("NSDocument.makeWindowControllers()")
    }

    /// Shows the windows associated with the document.
    ///
    /// - Note: Pending in AtomicKit: Requires document window management.
    open func showWindows() {
        AtomicKitPending.note("NSDocument.showWindows()")
    }

    /// Encodes the document in the requested format.
    ///
    /// - Note: Pending in AtomicKit: Throws a feature-unsupported error.
    open func data(ofType typeName: String) throws -> Data {
        AtomicKitPending.note("NSDocument.data(ofType:)")
        throw CocoaError(.featureUnsupported)
    }

    /// Loads the document from encoded data.
    ///
    /// - Note: Pending in AtomicKit: Throws a feature-unsupported error.
    open nonisolated func read(from data: Data, ofType typeName: String) throws {
        AtomicKitPending.note("NSDocument.read(from:ofType:)")
        throw CocoaError(.featureUnsupported)
    }

    /// Loads the document from a file URL.
    ///
    /// - Note: Pending in AtomicKit: Throws a feature-unsupported error.
    open nonisolated func read(from url: URL, ofType typeName: String) throws {
        AtomicKitPending.note("NSDocument.read(from:ofType:)")
        throw CocoaError(.featureUnsupported)
    }

    /// Writes the document to a file URL.
    ///
    /// - Note: Pending in AtomicKit: Throws a feature-unsupported error.
    open nonisolated func write(to url: URL, ofType typeName: String) throws {
        AtomicKitPending.note("NSDocument.write(to:ofType:)")
        throw CocoaError(.featureUnsupported)
    }

    /// Records an edit or a change to the saved state.
    ///
    /// - Note: Pending in AtomicKit: Requires document change tracking.
    open func updateChangeCount(_ change: NSDocument.ChangeType) {
        AtomicKitPending.note("NSDocument.updateChangeCount(_:)")
    }

    /// Updates the recorded changes after a save operation.
    ///
    /// - Note: Pending in AtomicKit: Requires document change tracking.
    open func updateChangeCount(withToken changeCountToken: Any, for saveOperation: NSDocument.SaveOperationType) {
        AtomicKitPending.note("NSDocument.updateChangeCount(withToken:for:)")
    }

    /// Schedules a later autosave.
    ///
    /// - Note: Pending in AtomicKit: Requires a document autosave scheduler.
    open func scheduleAutosaving() {
        AtomicKitPending.note("NSDocument.scheduleAutosaving()")
    }

    /// Autosaves and reports completion to a delegate.
    ///
    /// - Note: Pending in AtomicKit: Requires autosaving and a Swift action dispatch mechanism for the selector callback.
    open func autosave(withDelegate delegate: Any?, didAutosave didAutosaveSelector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
        AtomicKitPending.note("NSDocument.autosave(withDelegate:didAutosave:contextInfo:)")
    }

    /// Receives notification that an external change affected the file.
    ///
    /// - Note: Pending in AtomicKit: Requires file coordination.
    open nonisolated func presentedItemDidChange() {
        AtomicKitPending.note("NSDocument.presentedItemDidChange()")
    }

    /// Closes the document and its windows.
    ///
    /// - Note: Pending in AtomicKit: Requires document lifecycle management.
    open func close() {
        AtomicKitPending.note("NSDocument.close()")
    }

    /// Handles a request to save the document.
    ///
    /// - Note: Pending in AtomicKit: Requires document saving.
    open func save(_ sender: Any?) {
        AtomicKitPending.note("NSDocument.save(_:)")
    }

    /// Presents a document error to the user.
    ///
    /// - Note: Pending in AtomicKit: Returns false without presenting a dialog.
    @discardableResult
    open func presentError(_ error: any Error) -> Bool {
        AtomicKitPending.note("NSDocument.presentError(_:)")
        return false
    }

    /// Looks up the extension for the file type and save operation.
    ///
    /// - Note: Pending in AtomicKit: Returns nil.
    open nonisolated func fileNameExtension(forType typeName: String, saveOperation: NSDocument.SaveOperationType) -> String? {
        AtomicKitPending.note("NSDocument.fileNameExtension(forType:saveOperation:)")
        return nil
    }

    /// Checks whether a document window may close and reports the decision.
    ///
    /// - Note: Pending in AtomicKit: Requires a Swift action dispatch mechanism for the selector callback.
    open func shouldCloseWindowController(_ windowController: NSWindowController, delegate: Any?, shouldClose shouldCloseSelector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
        AtomicKitPending.note("NSDocument.shouldCloseWindowController(_:delegate:shouldClose:contextInfo:)")
    }

    /// Checks whether the document may close and reports the decision.
    ///
    /// - Note: Pending in AtomicKit: Requires a Swift action dispatch mechanism for the selector callback.
    open func canClose(withDelegate delegate: Any, shouldClose shouldCloseSelector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
        AtomicKitPending.note("NSDocument.canClose(withDelegate:shouldClose:contextInfo:)")
    }
}
#endif
