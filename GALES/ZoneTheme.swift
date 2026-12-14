import SwiftUI

enum ZoneType: Int, CaseIterable {
    case product = 0
    case data = 1
    case cloud = 2
    case ai = 3
    case quant = 4
    case terminal = 5
    
    var title: String {
        switch self {
        case .product: return "Product"
        case .data: return "Data"
        case .cloud: return "Cloud"
        case .ai: return "AI Neural"
        case .quant: return "Quant Market"
        case .terminal: return "Terminal Shell"
        }
    }
    
    /// Zones that force dark mode regardless of user preference
    var forcesDarkMode: Bool {
        switch self {
        case .ai, .quant, .terminal: return true
        default: return false
        }
    }
    
    /// Whether this zone supports light mode (used by SettingsView to show/hide toggle)
    var supportsLightMode: Bool {
        return !forcesDarkMode
    }
    
    var domainFlavor: String {
        switch self {
        case .product: return "Frontend state, UI rendering, user cart sessions, caching, debouncing"
        case .data: return "ETL pipelines, stream processing, map-reduce, frequency counting, data deduplication"
        case .cloud: return "Distributed systems, microservices, load balancers, rate limiters, dynamic connectivity"
        case .ai: return "ML products, recommendation feeds, search rankings, content moderation tools, model serving dashboards"
        case .quant: return "Trading platforms, portfolio dashboards, price feeds, transaction ledgers, risk analytics tools"
        case .terminal: return "CLI tools, file systems, process managers, log parsers, build pipelines"
        }
    }

    var allowedPatterns: [String] {
        switch self {
        case .product: return ["Hash Map", "Two Pointers", "Sliding Window", "Binary Search", "Stack / Queue"]
        case .data: return ["Hash Map", "Heap / Priority Queue", "Graph BFS / DFS", "Sorting", "Tree Traversal"]
        case .cloud: return ["Union Find", "Topological Sort", "Intervals", "Graph BFS / DFS", "System Design"]
        case .ai: return ["Dynamic Programming", "Hash Map", "Tree Traversal", "Heap / Priority Queue", "System Design"]
        case .quant: return ["Stack / Queue", "Sliding Window", "Two Pointers", "Binary Search", "Heap / Priority Queue"]
        case .terminal: return ["Bit Manipulation", "Math & Geometry", "Two Pointers", "System Design"]
        }
    }
    
    var primaryColor: Color {
        primaryColor(isLightMode: false)
    }
    
    func primaryColor(isLightMode: Bool = false) -> Color {
        switch self {
        case .product:
            // Neubrutalism: stark black accents on light, white on dark
            return isLightMode ? Color.black : Color.white
        case .data:
            // Skeuomorphic green
            return isLightMode ? Color(red: 0.04, green: 0.72, blue: 0.38) : Color(red: 0.04, green: 0.90, blue: 0.45)
        case .cloud:
            return isLightMode ? Color(red: 0.15, green: 0.42, blue: 0.88) : Color(red: 0.40, green: 0.65, blue: 1.0)
        case .ai:
            // Purple neural
            return Color(red: 0.66, green: 0.33, blue: 0.97)
        case .quant:
            // Amber/gold HFT
            return Color(red: 1.0, green: 0.72, blue: 0.08)
        case .terminal:
            // Phosphor green
            return Color(red: 0.0, green: 1.0, blue: 0.25)
        }
    }
    
    func textPrimaryColor(isLightMode: Bool = false) -> Color {
        switch self {
        case .product:
            return isLightMode ? Color.black : Color.white
        case .terminal:
            return Color(red: 0.0, green: 1.0, blue: 0.25)
        case .quant:
            return Color(red: 1.0, green: 0.85, blue: 0.55)
        default:
            return isLightMode ? Color(red: 0.07, green: 0.07, blue: 0.07) : Color.white
        }
    }
    
    func textSecondaryColor(isLightMode: Bool = false) -> Color {
        switch self {
        case .terminal:
            return Color(red: 0.0, green: 0.7, blue: 0.18)
        case .quant:
            return Color(red: 0.7, green: 0.55, blue: 0.25)
        default:
            return isLightMode ? Color(white: 0.35) : Color(white: 0.7)
        }
    }
    
    /// Option button corner radius per zone
    var optionCornerRadius: CGFloat {
        switch self {
        case .product: return 4
        case .data: return 10
        case .cloud: return 16
        case .ai: return 16
        case .quant: return 4
        case .terminal: return 2
        }
    }
    
    var accentGlow: Color {
        accentGlow(isLightMode: false)
    }
    
    func accentGlow(isLightMode: Bool = false) -> Color {
        switch self {
        case .product:
            return isLightMode ? Color.black.opacity(0.06) : Color.white.opacity(0.12)
        default:
            return primaryColor(isLightMode: isLightMode).opacity(0.35)
        }
    }
    
    var backgroundGradient: LinearGradient {
        backgroundGradient(isLightMode: false)
    }
    
    func backgroundGradient(isLightMode: Bool = false) -> LinearGradient {
        switch self {
        case .product:
            if isLightMode {
                // Neubrutalism: warm cream
                return LinearGradient(
                    colors: [Color(red: 1.0, green: 0.99, blue: 0.96), Color(red: 0.98, green: 0.96, blue: 0.92)],
                    startPoint: .top, endPoint: .bottom
                )
            } else {
                return LinearGradient(
                    colors: [Color(red: 0.13, green: 0.13, blue: 0.11), Color(red: 0.08, green: 0.08, blue: 0.06)],
                    startPoint: .top, endPoint: .bottom
                )
            }
        case .data:
            if isLightMode {
                // Skeuomorphic: brushed metal warm gray-green
                return LinearGradient(
                    colors: [Color(red: 0.92, green: 0.95, blue: 0.92), Color(red: 0.85, green: 0.90, blue: 0.86)],
                    startPoint: .top, endPoint: .bottom
                )
            } else {
                return LinearGradient(
                    colors: [Color(red: 0.02, green: 0.08, blue: 0.04), Color.black],
                    startPoint: .top, endPoint: .bottom
                )
            }
        case .cloud:
            if isLightMode {
                return LinearGradient(
                    colors: [
                        Color(red: 0.90, green: 0.95, blue: 1.0),
                        Color(red: 0.83, green: 0.90, blue: 0.98),
                        Color(red: 0.88, green: 0.94, blue: 1.0)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            } else {
                return LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.08, blue: 0.18),
                        Color(red: 0.02, green: 0.04, blue: 0.10),
                        Color(red: 0.06, green: 0.03, blue: 0.14)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            }
        case .ai:
            // Always dark: deep void purple
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.02, blue: 0.12), Color(red: 0.02, green: 0.01, blue: 0.06)],
                startPoint: .top, endPoint: .bottom
            )
        case .quant:
            // Always dark: Bloomberg terminal black
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.05, blue: 0.02), Color(red: 0.02, green: 0.02, blue: 0.01)],
                startPoint: .top, endPoint: .bottom
            )
        case .terminal:
            // Always dark: pure black
            return LinearGradient(
                colors: [Color(red: 0.02, green: 0.02, blue: 0.0), Color.black],
                startPoint: .top, endPoint: .bottom
            )
        }
    }
}

enum CompanySurge: String, CaseIterable {
    // Zone 0: Product
    case meta = "META_SURGE"
    case uber = "UBER_SURGE"
    case airbnb = "AIRBNB_SURGE"
    case stripe = "STRIPE_SURGE"
    case spotify = "SPOTIFY_SURGE"
    case notion = "NOTION_SURGE"
    // Zone 1: Data
    case amazon = "AMAZON_SURGE"
    case netflix = "NETFLIX_SURGE"
    case databricks = "DATABRICKS_SURGE"
    case snowflake = "SNOWFLAKE_SURGE"
    // Zone 2: Cloud
    case google = "GOOGLE_SURGE"
    case microsoft = "MICROSOFT_SURGE"
    case cloudflare = "CLOUDFLARE_SURGE"
    // Zone 3: AI
    case openai = "OPENAI_SURGE"
    case anthropic = "ANTHROPIC_SURGE"
    case scale = "SCALE_SURGE"
    // Zone 4: Quant
    case bloomberg = "BLOOMBERG_SURGE"
    case robinhood = "ROBINHOOD_SURGE"
    case blackrock = "BLACKROCK_SURGE"
    // Zone 5: Terminal
    case citadel = "CITADEL_SURGE"
    case janeStreet = "JANESTREET_SURGE"
    case apple = "APPLE_SURGE"
    
    case none = "NONE"
    
    var title: String {
        switch self {
        case .meta: return "META SURGE"
        case .uber: return "UBER SURGE"
        case .airbnb: return "AIRBNB SURGE"
        case .stripe: return "STRIPE SURGE"
        case .spotify: return "SPOTIFY SURGE"
        case .notion: return "NOTION SURGE"
        case .amazon: return "AMAZON SURGE"
        case .netflix: return "NETFLIX SURGE"
        case .databricks: return "DATABRICKS SURGE"
        case .snowflake: return "SNOWFLAKE SURGE"
        case .google: return "GOOGLE SURGE"
        case .microsoft: return "MICROSOFT SURGE"
        case .cloudflare: return "CLOUDFLARE SURGE"
        case .openai: return "OPENAI SURGE"
        case .anthropic: return "ANTHROPIC SURGE"
        case .scale: return "SCALE AI SURGE"
        case .bloomberg: return "BLOOMBERG SURGE"
        case .robinhood: return "ROBINHOOD SURGE"
        case .blackrock: return "BLACKROCK SURGE"
        case .citadel: return "CITADEL SURGE"
        case .janeStreet: return "JANE STREET SURGE"
        case .apple: return "APPLE SURGE"
        case .none: return ""
        }
    }
    
    /// Plain company name for copy, e.g. "Jane Street" (title is the all-caps "JANE STREET SURGE" badge).
    var companyName: String {
        switch self {
        case .openai: return "OpenAI"
        case .scale: return "Scale AI"
        case .blackrock: return "BlackRock"
        case .janeStreet: return "Jane Street"
        case .none: return ""
        default:
            return title.replacingOccurrences(of: " SURGE", with: "").capitalized
        }
    }
    
    /// Interview prestige. "Keep cooking" on an offer raises the minimum tier of the next one.
    var tier: Int {
        switch self {
        case .google, .openai, .anthropic, .citadel, .janeStreet: return 3
        case .meta, .amazon, .microsoft, .stripe, .netflix, .apple, .blackrock: return 2
        case .none: return 0
        default: return 1
        }
    }
    
    var tierLabel: String {
        switch tier {
        case 3: return "TOP TIER"
        case 2: return "BIG TECH"
        default: return "RISING"
        }
    }
    
    var allowedZones: [ZoneType] {
        switch self {
        case .meta: return [.product, .data, .cloud, .ai, .terminal]
        case .uber: return [.product, .data, .terminal]
        case .airbnb, .stripe, .spotify, .notion: return [.product]
        case .amazon: return [.data, .cloud, .terminal]
        case .netflix: return [.product, .data, .cloud, .terminal]
        case .databricks, .snowflake: return [.data]
        case .google: return [.cloud, .ai, .terminal]
        case .microsoft: return [.cloud, .terminal]
        case .cloudflare: return [.cloud, .terminal]
        case .openai, .anthropic, .scale: return [.ai]
        case .bloomberg, .robinhood, .blackrock: return [.quant]
        case .citadel, .janeStreet, .apple: return [.terminal]
        case .none: return []
        }
    }
    
    var fontDesign: Font.Design {
        switch self {
        case .airbnb, .stripe, .spotify, .robinhood: return .rounded
        case .notion, .openai, .anthropic, .blackrock: return .serif
        case .citadel, .janeStreet, .bloomberg, .amazon, .databricks, .snowflake, .cloudflare, .scale, .microsoft: return .monospaced
        default: return .default
        }
    }
    
    var primaryColor: Color {
        switch self {
        case .meta: return Color(red: 0.10, green: 0.55, blue: 1.0)
        case .uber: return Color.white
        case .airbnb: return Color(red: 1.0, green: 0.35, blue: 0.37)
        case .stripe: return Color(red: 0.45, green: 0.40, blue: 1.0)
        case .notion: return Color.black
        case .spotify: return Color(red: 0.11, green: 0.84, blue: 0.38)
        case .amazon: return Color(red: 1.0, green: 0.60, blue: 0.0)
        case .netflix: return Color(red: 0.90, green: 0.10, blue: 0.15)
        case .databricks: return Color(red: 1.0, green: 0.30, blue: 0.18)
        case .snowflake: return Color(red: 0.20, green: 0.75, blue: 0.95)
        case .google: return Color(red: 0.30, green: 0.55, blue: 1.0)
        case .microsoft: return Color(red: 0.10, green: 0.55, blue: 0.95)
        case .cloudflare: return Color(red: 0.98, green: 0.55, blue: 0.15)
        case .openai: return Color(red: 0.06, green: 0.75, blue: 0.60)
        case .anthropic: return Color(red: 0.85, green: 0.47, blue: 0.34)
        case .scale: return Color(red: 0.60, green: 0.25, blue: 1.0)
        case .bloomberg: return Color(red: 1.0, green: 0.72, blue: 0.08)
        case .robinhood: return Color(red: 0.0, green: 1.0, blue: 0.53)
        case .blackrock: return Color(red: 0.95, green: 0.78, blue: 0.25)
        case .citadel: return Color(red: 0.45, green: 0.75, blue: 1.0)
        case .janeStreet: return Color(red: 0.0, green: 0.85, blue: 0.55)
        case .apple: return Color.black
        case .none: return .clear
        }
    }
    
    var gradientColors: [Color] {
        switch self {
        case .google:
            return [
                Color(red: 0.26, green: 0.52, blue: 0.96), // Blue
                Color(red: 0.92, green: 0.26, blue: 0.21), // Red
                Color(red: 0.98, green: 0.73, blue: 0.02), // Yellow
                Color(red: 0.20, green: 0.66, blue: 0.33)  // Green
            ]
        case .stripe:
            return [Color(red: 0.39, green: 0.35, blue: 0.96), Color(red: 0.0, green: 0.82, blue: 1.0)]
        case .meta:
            return [Color(red: 0.0, green: 0.4, blue: 1.0), Color(red: 0.63, green: 0.20, blue: 1.0), Color(red: 1.0, green: 0.20, blue: 0.40)]
        case .netflix:
            return [Color(red: 0.90, green: 0.04, blue: 0.08), .black]
        case .spotify:
            return [Color(red: 0.07, green: 0.07, blue: 0.07), Color(red: 0.11, green: 0.84, blue: 0.38).opacity(0.3)]
        case .anthropic:
            return [Color(red: 0.89, green: 0.84, blue: 0.76).opacity(0.3), Color(red: 0.15, green: 0.12, blue: 0.10)]
        case .openai:
            return [Color(red: 0.06, green: 0.65, blue: 0.54).opacity(0.4), Color(red: 0.02, green: 0.02, blue: 0.02)]
        case .apple:
            return [Color.white.opacity(0.8), Color.white.opacity(0.2)]
        case .notion:
            return [Color(red: 0.98, green: 0.97, blue: 0.95), Color(red: 0.92, green: 0.90, blue: 0.87)]
        case .uber:
            return [Color.black, Color(white: 0.08)]
        case .amazon:
            return [Color(red: 0.06, green: 0.08, blue: 0.12), Color(red: 0.09, green: 0.13, blue: 0.20), Color(red: 0.04, green: 0.05, blue: 0.07)]
        case .robinhood:
            return [Color(red: 0.04, green: 0.06, blue: 0.05), Color(red: 0.01, green: 0.02, blue: 0.02), Color.black]
        case .microsoft:
            return [Color(red: 0.05, green: 0.07, blue: 0.14), Color(red: 0.02, green: 0.04, blue: 0.09)]
        case .cloudflare:
            return [Color(red: 0.10, green: 0.06, blue: 0.03), Color(red: 0.04, green: 0.04, blue: 0.04)]
        case .snowflake:
            return [Color(red: 0.04, green: 0.08, blue: 0.14), Color(red: 0.02, green: 0.04, blue: 0.08)]
        case .databricks:
            return [Color(red: 0.10, green: 0.04, blue: 0.04), Color(red: 0.04, green: 0.02, blue: 0.02)]
        case .scale:
            return [Color(red: 0.08, green: 0.02, blue: 0.14), Color(red: 0.03, green: 0.01, blue: 0.06)]
        case .blackrock:
            return [Color(red: 0.0, green: 0.08, blue: 0.18), Color(red: 0.0, green: 0.04, blue: 0.10)]
        case .airbnb:
            return [Color(red: 1.0, green: 0.96, blue: 0.95), Color(red: 0.98, green: 0.92, blue: 0.90)]
        case .citadel:
            return [Color(red: 0.0, green: 0.10, blue: 0.22), Color(red: 0.0, green: 0.06, blue: 0.14)]
        case .janeStreet:
            return [Color(red: 0.02, green: 0.06, blue: 0.04), Color(red: 0.0, green: 0.02, blue: 0.01)]
        case .bloomberg:
            return [Color(red: 0.06, green: 0.04, blue: 0.0), Color(red: 0.02, green: 0.02, blue: 0.0)]
        default:
            return [primaryColor.opacity(0.7), primaryColor.opacity(0.2)]
        }
    }
    
    var forcesLightMode: Bool {
        switch self {
        // Anthropic's background and chat UI are dark, so it must not force light text.
        case .notion, .apple, .airbnb: return true
        default: return false
        }
    }
    
    var forcesDarkMode: Bool {
        switch self {
        case .openai, .anthropic, .meta, .netflix, .spotify, .stripe, .uber, .bloomberg, .citadel, .janeStreet, .amazon, .robinhood, .microsoft, .cloudflare, .snowflake, .databricks, .scale, .blackrock: return true
        default: return false
        }
    }
    
    // MARK: - Badge Styling (Header Chip)
    
    /// Whether this surge uses a light-background card/badge
    var isLightSurge: Bool {
        return forcesLightMode
    }
    
    /// Asset logo image name for this company surge
    var logoImageName: String? {
        switch self {
        case .meta: return "MetaLogo"
        case .uber: return "UberLogo"
        case .airbnb: return "AirbnbLogo"
        case .stripe: return "StripeLogo"
        case .spotify: return "SpotifyLogo"
        case .notion: return "NotionLogo"
        case .amazon: return "AmazonLogo"
        case .netflix: return "NetflixLogo"
        case .databricks: return "DatabricksLogo"
        case .snowflake: return "SnowflakeLogo"
        case .google: return "GoogleLogo"
        case .microsoft: return "MicrosoftLogo"
        case .cloudflare: return "CloudflareLogo"
        case .openai: return "OpenAILogo"
        case .anthropic: return "AnthropicLogo"
        case .scale: return "ScaleLogo"
        case .bloomberg: return "BloombergLogo"
        case .robinhood: return "RobinhoodLogo"
        case .blackrock: return "BlackRockLogo"
        case .citadel: return "CitadelLogo"
        case .janeStreet: return "JaneStreetLogo"
        case .apple: return "AppleLogo"
        case .none: return nil
        }
    }
    
    /// Per-company badge icon
    var badgeIcon: String {
        switch self {
        case .meta: return "infinity"
        case .google: return "circle.grid.2x2.fill"
        case .apple: return "apple.logo"
        case .stripe: return "creditcard.fill"
        case .netflix: return "play.rectangle.fill"
        case .spotify: return "waveform"
        case .uber: return "car.fill"
        case .airbnb: return "house.fill"
        case .notion: return "doc.text.fill"
        case .amazon: return "shippingbox.fill"
        case .databricks: return "square.3.layers.3d"
        case .snowflake: return "snowflake"
        case .microsoft: return "square.grid.2x2.fill"
        case .cloudflare: return "shield.fill"
        case .openai: return "brain.fill"
        case .anthropic: return "text.bubble.fill"
        case .scale: return "scalemass.fill"
        case .bloomberg: return "chart.line.uptrend.xyaxis"
        case .robinhood: return "chart.line.uptrend.xyaxis"
        case .blackrock: return "building.columns.fill"
        case .citadel: return "building.2.fill"
        case .janeStreet: return "function"
        case .none: return "bolt.fill"
        }
    }
    
    var badgeTextColor: Color {
        switch self {
        case .apple, .notion: return .black
        case .airbnb: return Color(red: 1.0, green: 0.35, blue: 0.37)
        case .anthropic: return Color(red: 0.85, green: 0.47, blue: 0.34)
        case .openai: return Color(red: 0.06, green: 0.65, blue: 0.54)
        case .citadel: return Color(red: 0.65, green: 0.75, blue: 0.90)
        case .janeStreet: return Color(red: 0.0, green: 0.85, blue: 0.55)
        case .bloomberg: return Color(red: 1.0, green: 0.72, blue: 0.08)
        case .robinhood: return Color(red: 0.0, green: 1.0, blue: 0.53)
        case .amazon: return Color(red: 1.0, green: 0.60, blue: 0.0)
        case .cloudflare: return Color(red: 0.95, green: 0.50, blue: 0.13)
        case .snowflake: return Color(red: 0.16, green: 0.71, blue: 0.91)
        case .databricks: return Color(red: 1.0, green: 0.21, blue: 0.13)
        case .scale: return Color(red: 0.44, green: 0.07, blue: 0.91)
        case .blackrock: return Color(red: 0.83, green: 0.69, blue: 0.22)
        default: return .white
        }
    }
    
    
    var badgeBorderColor: Color {
        switch self {
        case .apple: return Color.black.opacity(0.15)
        case .notion: return Color.black.opacity(0.2)
        case .airbnb: return Color(red: 1.0, green: 0.35, blue: 0.37).opacity(0.3)
        case .anthropic: return Color(red: 0.89, green: 0.84, blue: 0.76).opacity(0.4)
        case .openai: return Color(red: 0.06, green: 0.65, blue: 0.54).opacity(0.5)
        case .bloomberg: return Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.4)
        case .robinhood: return Color(red: 0.0, green: 1.0, blue: 0.53).opacity(0.5)
        case .amazon: return Color(red: 1.0, green: 0.60, blue: 0.0).opacity(0.4)
        case .microsoft: return Color(red: 0.0, green: 0.47, blue: 0.83).opacity(0.4)
        case .cloudflare: return Color(red: 0.95, green: 0.50, blue: 0.13).opacity(0.4)
        case .snowflake: return Color(red: 0.16, green: 0.71, blue: 0.91).opacity(0.4)
        case .databricks: return Color(red: 1.0, green: 0.21, blue: 0.13).opacity(0.4)
        case .scale: return Color(red: 0.44, green: 0.07, blue: 0.91).opacity(0.5)
        case .blackrock: return Color(red: 0.83, green: 0.69, blue: 0.22).opacity(0.4)
        case .citadel: return Color(red: 0.3, green: 0.45, blue: 0.65).opacity(0.5)
        case .janeStreet: return Color(red: 0.0, green: 0.62, blue: 0.42).opacity(0.5)
        default: return Color.clear
        }
    }
    
    var badgeBorderWidth: CGFloat {
        switch self {
        case .apple, .notion, .airbnb: return 1
        case .anthropic, .openai, .bloomberg, .robinhood, .amazon, .microsoft, .cloudflare, .snowflake, .databricks, .scale, .blackrock, .citadel, .janeStreet: return 1
        default: return 0
        }
    }
    
    // MARK: - Card Styling (Challenge Card Chrome)
    
    var surgeCardCornerRadius: CGFloat {
        switch self {
        case .apple: return 22
        case .google: return 28
        case .spotify, .airbnb, .robinhood: return 22
        case .stripe: return 16
        case .meta: return 24
        case .notion: return 8
        case .anthropic: return 16
        case .openai: return 18
        case .netflix: return 8
        case .bloomberg, .citadel, .janeStreet, .amazon, .cloudflare, .databricks, .microsoft, .snowflake, .scale, .blackrock: return 6
        case .uber: return 6
        default: return 12
        }
    }
    
    var surgeCardBorderWidth: CGFloat {
        switch self {
        case .meta, .google, .spotify: return 0
        case .apple: return 0.5
        case .notion: return 1
        case .stripe: return 1.5
        case .anthropic: return 1
        case .openai: return 1
        case .netflix: return 0
        case .bloomberg: return 1
        case .robinhood: return 1.5
        case .amazon: return 1
        case .microsoft: return 1
        case .cloudflare: return 1
        case .snowflake: return 1
        case .databricks: return 1
        case .scale: return 1
        case .blackrock: return 1.5
        case .citadel: return 1.5
        case .janeStreet: return 1
        default: return 1
        }
    }
    
    // MARK: - Surge Text Colors
    
    var surgeTextPrimary: Color {
        return isLightSurge ? .black : .white
    }
    
    var surgeTextSecondary: Color {
        return isLightSurge ? Color(white: 0.35) : Color(white: 0.6)
    }
    
    /// Option button background for unanswered state
    var surgeOptionBackground: Color {
        switch self {
        case .apple: return Color(white: 0.93)
        case .notion: return Color(red: 0.96, green: 0.95, blue: 0.93)
        case .airbnb: return Color(red: 1.0, green: 0.94, blue: 0.92)
        case .anthropic: return Color(red: 0.20, green: 0.17, blue: 0.14)
        case .openai: return Color(red: 0.10, green: 0.10, blue: 0.10)
        case .netflix: return Color(red: 0.10, green: 0.04, blue: 0.04)
        case .bloomberg: return Color(red: 0.10, green: 0.08, blue: 0.03)
        case .robinhood: return Color(red: 0.04, green: 0.10, blue: 0.06)
        case .amazon: return Color(red: 0.12, green: 0.14, blue: 0.20)
        case .microsoft: return Color(red: 0.08, green: 0.12, blue: 0.20)
        case .cloudflare: return Color(red: 0.14, green: 0.09, blue: 0.05)
        case .snowflake: return Color(red: 0.06, green: 0.12, blue: 0.20)
        case .databricks: return Color(red: 0.14, green: 0.06, blue: 0.05)
        case .scale: return Color(red: 0.10, green: 0.04, blue: 0.16)
        case .blackrock: return Color(red: 0.04, green: 0.10, blue: 0.18)
        case .citadel: return Color(red: 0.04, green: 0.10, blue: 0.18)
        case .janeStreet: return Color(red: 0.06, green: 0.10, blue: 0.07)
        case .stripe: return Color(red: 0.10, green: 0.08, blue: 0.20)
        case .spotify: return Color(red: 0.12, green: 0.12, blue: 0.12)
        case .meta: return Color(red: 0.10, green: 0.14, blue: 0.22)
        case .google: return Color(red: 0.15, green: 0.15, blue: 0.15)
        case .uber: return Color(red: 0.10, green: 0.10, blue: 0.10)
        default: return Color.white.opacity(0.1)
        }
    }
    
    /// Option button border for unanswered state
    var surgeOptionBorderColor: Color {
        switch self {
        case .apple: return Color.black.opacity(0.1)
        case .notion: return Color.black.opacity(0.12)
        case .airbnb: return primaryColor.opacity(0.3)
        case .anthropic: return Color(red: 0.89, green: 0.84, blue: 0.76).opacity(0.2)
        case .openai: return Color(red: 0.06, green: 0.65, blue: 0.54).opacity(0.25)
        case .bloomberg: return Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.2)
        case .robinhood: return Color(red: 0.0, green: 1.0, blue: 0.53).opacity(0.35)
        case .amazon: return Color(red: 1.0, green: 0.60, blue: 0.0).opacity(0.3)
        case .microsoft: return Color(red: 0.0, green: 0.47, blue: 0.83).opacity(0.3)
        case .cloudflare: return Color(red: 0.95, green: 0.50, blue: 0.13).opacity(0.3)
        case .snowflake: return Color(red: 0.16, green: 0.71, blue: 0.91).opacity(0.3)
        case .databricks: return Color(red: 1.0, green: 0.21, blue: 0.13).opacity(0.3)
        case .scale: return Color(red: 0.44, green: 0.07, blue: 0.91).opacity(0.35)
        case .blackrock: return Color(red: 0.83, green: 0.69, blue: 0.22).opacity(0.3)
        case .citadel: return Color(red: 0.3, green: 0.45, blue: 0.65).opacity(0.3)
        case .janeStreet: return Color(red: 0.0, green: 0.62, blue: 0.42).opacity(0.25)
        default: return primaryColor.opacity(0.3)
        }
    }
    
    var surgeOptionCornerRadius: CGFloat {
        switch self {
        case .apple: return 12
        case .google: return 14
        case .spotify, .airbnb, .robinhood: return 14
        case .notion, .bloomberg, .citadel, .janeStreet, .amazon, .cloudflare, .databricks, .microsoft, .snowflake, .scale, .blackrock: return 6
        case .stripe: return 10
        case .anthropic, .openai: return 12
        default: return 8
        }
    }
    
    /// Whether this surge uses frosted glass button style instead of liquid glass
    var usesFrostedButton: Bool {
        switch self {
        case .anthropic, .openai: return true
        default: return false
        }
    }
}
