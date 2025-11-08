import Foundation

public enum VideoScalingMode: String, CaseIterable, Codable {
    case aspectFit = "aspectFit"
    case aspectFill = "aspectFill"
    case fill = "fill"
    
    public var displayName: String {
        switch self {
        case .aspectFit: return "Fit"
        case .aspectFill: return "Fill"
        case .fill: return "Stretch"
        }
    }
}