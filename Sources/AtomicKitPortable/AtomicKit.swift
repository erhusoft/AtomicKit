// Module namespace for AtomicKit

// On Windows `import AtomicKit` brings the API of CoreText, as `import AppKit` brings CoreText on the Mac: code that
// lays out and draws text with CTLine, CTTypesetter or CTFont compiles unchanged.
#if !canImport(AppKit)
@_exported import AtomicCoreText
#endif
