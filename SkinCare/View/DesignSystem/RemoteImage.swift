//
//  RemoteImage.swift
//  SkinCare
//

import SwiftUI

/// A catalogue image that always resolves to something.
///
/// The plain `AsyncImage(url:content:placeholder:)` form keeps showing its
/// placeholder when a download fails, so a broken or blocked image URL left
/// a skeleton shimmering forever, which reads as a blank pink box. This view
/// shows the skeleton only while loading and an icon once loading fails or
/// there is no URL. The image is drawn as an overlay on a shape that takes
/// the caller's frame, so a fill-scaled photo can never widen the layout.
struct RemoteImage: View {
    let url: URL?
    var symbol: String = "bottle.condiment.fill"
    var cornerRadius: CGFloat = Radius.card

    init(_ urlString: String?, symbol: String = "bottle.condiment.fill", cornerRadius: CGFloat = Radius.card) {
        self.url = urlString.flatMap { URL(string: $0) }
        self.symbol = symbol
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color.brandBlush.opacity(0.45))
            .overlay {
                if let url {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            fallback
                        default:
                            SkeletonBox(cornerRadius: cornerRadius)
                        }
                    }
                } else {
                    fallback
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }

    private var fallback: some View {
        GeometryReader { geo in
            Image(systemName: symbol)
                .font(.system(size: max(14, min(geo.size.width, geo.size.height) * 0.32)))
                .foregroundColor(Color.brandPrimary.opacity(0.35))
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}
