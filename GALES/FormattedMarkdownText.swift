import SwiftUI

/// A SwiftUI view that renders Markdown (including headers, bullet/numbered lists, blockquotes, code blocks, horizontal rules)
/// and LaTeX math notation ($n$, $O(n)$, $O(N^2)$, etc.) cleanly.
struct FormattedMarkdownText: View {
    let rawText: String
    var font: Font = .system(size: 14, weight: .regular)
    var baseFontSize: CGFloat = 14
    var color: Color = .primary
    var lineSpacing: CGFloat = 4
    
    private enum MarkdownBlock {
        case header(level: Int, text: String)
        case bullet(text: String)
        case numbered(number: String, text: String)
        case quote(text: String)
        case codeBlock(language: String?, code: String)
        case divider
        case paragraph(text: String)
    }
    
    var body: some View {
        let blocks = parseBlocks(from: rawText)
        VStack(alignment: .leading, spacing: lineSpacing + 4) {
            ForEach(0..<blocks.count, id: \.self) { idx in
                renderBlock(blocks[idx])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    @ViewBuilder
    private func renderBlock(_ block: MarkdownBlock) -> some View {
        switch block {
        case .header(let level, let text):
            let headerFontSize: CGFloat = {
                switch level {
                case 1: return baseFontSize + 6
                case 2: return baseFontSize + 4
                case 3: return baseFontSize + 2
                default: return baseFontSize + 1
                }
            }()
            let headerWeight: Font.Weight = level <= 3 ? .bold : .semibold
            
            Text(LocalizedStringKey(text))
                .font(.system(size: headerFontSize, weight: headerWeight))
                .foregroundColor(color)
                .padding(.top, level <= 2 ? 6 : 2)
                
        case .bullet(let text):
            HStack(alignment: .top, spacing: 6) {
                Text("•")
                    .font(font)
                    .bold()
                    .foregroundColor(color.opacity(0.8))
                Text(LocalizedStringKey(text))
                    .font(font)
                    .foregroundColor(color)
                    .lineSpacing(lineSpacing)
            }
            
        case .numbered(let number, let text):
            HStack(alignment: .top, spacing: 6) {
                Text(number)
                    .font(font)
                    .bold()
                    .foregroundColor(color.opacity(0.8))
                Text(LocalizedStringKey(text))
                    .font(font)
                    .foregroundColor(color)
                    .lineSpacing(lineSpacing)
            }
            
        case .quote(let text):
            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(color.opacity(0.35))
                    .frame(width: 3)
                Text(LocalizedStringKey(text))
                    .font(font)
                    .italic()
                    .foregroundColor(color.opacity(0.9))
                    .lineSpacing(lineSpacing)
            }
            .padding(.vertical, 2)
            
        case .codeBlock(let language, let code):
            VStack(alignment: .leading, spacing: 4) {
                if let lang = language, !lang.isEmpty {
                    Text(lang.uppercased())
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(color.opacity(0.6))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(code)
                        .font(.system(size: max(11, baseFontSize - 2), design: .monospaced))
                        .foregroundColor(color)
                }
            }
            .padding(10)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(color.opacity(0.15), lineWidth: 1)
            )
            
        case .divider:
            Divider()
                .padding(.vertical, 4)
                
        case .paragraph(let text):
            Text(LocalizedStringKey(text))
                .font(font)
                .foregroundColor(color)
                .lineSpacing(lineSpacing)
        }
    }
    
    private func parseBlocks(from raw: String) -> [MarkdownBlock] {
        let processedText = formatMarkdownWithMath(raw)
        let lines = processedText.components(separatedBy: .newlines)
        var blocks: [MarkdownBlock] = []
        
        var inCodeBlock = false
        var codeBuffer: [String] = []
        var codeLang: String? = nil
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            
            // Code Block delimiter
            if trimmed.hasPrefix("```") {
                if inCodeBlock {
                    blocks.append(.codeBlock(language: codeLang, code: codeBuffer.joined(separator: "\n")))
                    codeBuffer.removeAll()
                    codeLang = nil
                    inCodeBlock = false
                } else {
                    inCodeBlock = true
                    let lang = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                    codeLang = lang.isEmpty ? nil : lang
                }
                continue
            }
            
            if inCodeBlock {
                codeBuffer.append(line)
                continue
            }
            
            if trimmed.isEmpty {
                continue
            }
            
            // Horizontal Rule
            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                blocks.append(.divider)
                continue
            }
            
            // Headers (# Header, ## Header, ### Header)
            if trimmed.hasPrefix("#") {
                var level = 0
                for char in trimmed {
                    if char == "#" { level += 1 } else { break }
                }
                if level >= 1 && level <= 6 {
                    let headerText = String(trimmed.dropFirst(level)).trimmingCharacters(in: .whitespaces)
                    if !headerText.isEmpty {
                        blocks.append(.header(level: level, text: headerText))
                        continue
                    }
                }
            }
            
            // Bullet List (- item, * item, + item)
            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ") {
                let itemText = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                blocks.append(.bullet(text: itemText))
                continue
            }
            
            // Numbered List (1. item, 2. item)
            if let match = trimmed.range(of: "^\\d+\\.\\s+", options: .regularExpression) {
                let numStr = String(trimmed[match]).trimmingCharacters(in: .whitespaces)
                let itemText = String(trimmed[match.upperBound...]).trimmingCharacters(in: .whitespaces)
                blocks.append(.numbered(number: numStr, text: itemText))
                continue
            }
            
            // Blockquote (> text)
            if trimmed.hasPrefix(">") {
                let quoteText = String(trimmed.dropFirst(1)).trimmingCharacters(in: .whitespaces)
                blocks.append(.quote(text: quoteText))
                continue
            }
            
            // Default: Paragraph line
            blocks.append(.paragraph(text: line))
        }
        
        if inCodeBlock && !codeBuffer.isEmpty {
            blocks.append(.codeBlock(language: codeLang, code: codeBuffer.joined(separator: "\n")))
        }
        
        return blocks
    }
    
    private func formatMarkdownWithMath(_ text: String) -> String {
        Self.prettifyMath(text)
    }
    
    /// Converts `$...$` / `$$...$$` LaTeX into readable Unicode (bolded), and cleans stray LaTeX
    /// commands in prose. Sub/superscript rewriting only happens inside math, so identifiers like
    /// `max_index` or `x^2` inside normal text/code are left alone.
    static func prettifyMath(_ text: String) -> String {
        var result = text
        
        // 1. Block math $$ ... $$
        result = replaceMatches(in: result, pattern: "\\$\\$([\\s\\S]*?)\\$\\$") { "\n**\(cleanLaTeX($0, inMath: true))**\n" }
        
        // 2. Inline math $ ... $ (excluding currency like $100, $90k, $0.10)
        result = replaceMatches(in: result, pattern: "\\$(?!\\d+(?:\\.\\d+)?k?\\b)([^\\$\n]+?)\\$") { "**\(cleanLaTeX($0, inMath: true))**" }
        
        // 3. Stray LaTeX commands in general prose (no sub/superscript rewriting here)
        return cleanLaTeX(result, inMath: false)
    }
    
    private static func replaceMatches(in text: String, pattern: String, transform: (String) -> String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        var result = text
        for match in regex.matches(in: result, range: NSRange(location: 0, length: result.utf16.count)).reversed() {
            guard let inner = Range(match.range(at: 1), in: result), let full = Range(match.range, in: result) else { continue }
            result.replaceSubrange(full, with: transform(String(result[inner])))
        }
        return result
    }
    
    /// Longest commands first so `\\leq` isn't eaten by `\\le`, `\\infty` by `\\in`, etc.
    private static let latexSymbols: [(String, String)] = {
        let table: [(String, String)] = [
            ("\\mathcal{O}", "O"), ("\\mathcal{o}", "o"), ("\\mathcal{Theta}", "Θ"), ("\\mathcal{Omega}", "Ω"),
            ("\\leftrightarrow", "↔"), ("\\Leftrightarrow", "⇔"), ("\\rightarrow", "→"), ("\\leftarrow", "←"),
            ("\\Rightarrow", "⇒"), ("\\Leftarrow", "⇐"), ("\\subseteq", "⊆"), ("\\emptyset", "∅"),
            ("\\epsilon", "ε"), ("\\approx", "≈"), ("\\lambda", "λ"), ("\\subset", "⊂"), ("\\notin", "∉"),
            ("\\infty", "∞"), ("\\Theta", "Θ"), ("\\theta", "θ"), ("\\Omega", "Ω"), ("\\omega", "ω"),
            ("\\alpha", "α"), ("\\gamma", "γ"), ("\\delta", "δ"), ("\\Delta", "Δ"), ("\\sigma", "σ"),
            ("\\Sigma", "Σ"), ("\\times", "×"), ("\\cdot", "·"), ("\\ldots", "…"), ("\\dots", "…"),
            ("\\beta", "β"), ("\\prod", "∏"), ("\\sqrt", "√"), ("\\sum", "∑"), ("\\leq", "≤"), ("\\geq", "≥"),
            ("\\neq", "≠"), ("\\log", "log"), ("\\exp", "exp"), ("\\lim", "lim"), ("\\max", "max"),
            ("\\min", "min"), ("\\cup", "∪"), ("\\cap", "∩"), ("\\pi", "π"), ("\\ln", "ln"), ("\\le", "≤"),
            ("\\ge", "≥"), ("\\ne", "≠"), ("\\in", "∈"), ("\\to", "→"), ("\\left", ""), ("\\right", ""),
            ("\\,", " "), ("\\;", " "), ("\\!", "")
        ]
        return table.sorted { $0.0.count > $1.0.count }
    }()
    
    private static let superscripts: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "n": "ⁿ", "N": "ᴺ", "k": "ᵏ", "K": "ᴷ", "m": "ᵐ", "M": "ᴹ", "d": "ᵈ", "t": "ᵗ", "x": "ˣ", "y": "ʸ",
        "T": "ᵀ", "i": "ⁱ", "+": "⁺", "-": "⁻"
    ]
    private static let subscripts: [Character: Character] = [
        "0": "₀", "1": "₁", "2": "₂", "3": "₃", "i": "ᵢ", "j": "ⱼ", "k": "ₖ", "n": "ₙ", "m": "ₘ", "t": "ₜ"
    ]
    
    private static func cleanLaTeX(_ input: String, inMath: Bool) -> String {
        var str = input
        // Font/text wrappers: \text{softmax} -> softmax
        str = str.replacingOccurrences(of: "\\\\(?:text|mathrm|mathbf|mathit|mathbb|operatorname)\\{([^}]*)\\}", with: "$1", options: .regularExpression)
        // \frac{a}{b} -> (a)/(b)
        str = str.replacingOccurrences(of: "\\\\frac\\{([^}]*)\\}\\{([^}]*)\\}", with: "($1)/($2)", options: .regularExpression)
        for (latex, symbol) in latexSymbols {
            str = str.replacingOccurrences(of: latex, with: symbol)
        }
        guard inMath else {
            // Prose: keep the old O(n^2) -> O(n²) nicety, but never touch `_` (snake_case identifiers).
            return applyScripts(str, marker: "^", map: superscripts)
        }
        
        // ^{...}/_{...} groups and single-character scripts, only when every char has a Unicode form.
        str = applyScripts(str, marker: "^", map: superscripts)
        str = applyScripts(str, marker: "_", map: subscripts)
        return str.replacingOccurrences(of: "{", with: "").replacingOccurrences(of: "}", with: "")
    }
    
    private static func applyScripts(_ text: String, marker: Character, map: [Character: Character]) -> String {
        var out = ""
        var chars = Array(text)[...]
        while let c = chars.first {
            chars = chars.dropFirst()
            guard c == marker, let next = chars.first else { out.append(c); continue }
            var group: [Character]
            var rest = chars
            if next == "{", let close = chars.firstIndex(of: "}") {
                group = Array(chars[chars.index(after: chars.startIndex)..<close])
                rest = chars[chars.index(after: close)...]
            } else {
                group = [next]
                rest = chars.dropFirst()
            }
            let mapped = group.compactMap { map[$0] }
            if !group.isEmpty && mapped.count == group.count {
                out.append(contentsOf: mapped)
                chars = rest
            } else {
                out.append(c)  // leave as-is, e.g. x^{\\log n}
            }
        }
        return out
    }
}
