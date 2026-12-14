import SwiftUI

struct TypewriterText: View {
    let fullText: String
    var characterDelay: TimeInterval = 0.022
    var textColor: Color = .white
    var font: Font = .system(size: 14, weight: .regular)
    var lineSpacing: CGFloat = 4
    var onComplete: (() -> Void)? = nil
    
    @State private var displayedCount: Int = 0
    @State private var isComplete: Bool = false
    @State private var cursorVisible: Bool = true
    @State private var typingTask: Task<Void, Never>?
    
    /// What's revealed while typing: LaTeX already prettified, markdown emphasis markers removed
    /// (so half-typed `**` never flashes on screen). The final render uses full markdown.
    private var typingText: String {
        FormattedMarkdownText.prettifyMath(fullText).replacingOccurrences(of: "**", with: "")
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isComplete {
                FormattedMarkdownText(
                    rawText: fullText,
                    font: font,
                    color: textColor,
                    lineSpacing: lineSpacing
                )
            } else {
                HStack(alignment: .lastTextBaseline, spacing: 0) {
                    Text(verbatim: String(typingText.prefix(displayedCount)))
                        .font(font)
                        .foregroundColor(textColor)
                        .lineSpacing(lineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text("▌")
                        .font(font)
                        .foregroundColor(textColor)
                        .opacity(cursorVisible ? 0.9 : 0.15)
                        .animation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true), value: cursorVisible)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            skipToEnd()
        }
        .onAppear {
            beginTyping()
        }
        .onDisappear {
            typingTask?.cancel()
        }
        .onChange(of: fullText) { _ in
            // Reset for new question
            displayedCount = 0
            isComplete = false
            typingTask?.cancel()
            beginTyping()
        }
    }
    
    private func beginTyping() {
        cursorVisible = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            cursorVisible = true
        }
        
        let total = typingText.count
        guard total > 0 else {
            isComplete = true
            onComplete?()
            return
        }
        typingTask = Task { @MainActor in
            for i in 1...total {
                guard !Task.isCancelled, !isComplete else { return }
                try? await Task.sleep(nanoseconds: UInt64(characterDelay * 1_000_000_000))
                guard !Task.isCancelled, !isComplete else { return }
                displayedCount = i
            }
            isComplete = true
            onComplete?()
        }
    }
    
    private func skipToEnd() {
        guard !isComplete else { return }
        typingTask?.cancel()
        withAnimation(.easeOut(duration: 0.15)) {
            displayedCount = typingText.count
            isComplete = true
        }
        onComplete?()
    }
}
