import SwiftUI
import UIKit
import SceneKit

private let host = "oyna.kunefecraft.com.tr"
private let website = URL(string: "https://kunefecraft.com.tr/")!
private let gold = Color(red: 1, green: 0.72, blue: 0.27)
private let green = Color(red: 0.68, green: 0.82, blue: 0.43)
private let surface = Color(red: 0.15, green: 0.12, blue: 0.10)
private let appBackground = Color(red: 0.07, green: 0.055, blue: 0.045)

@main struct KunefeCraftApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView().preferredColorScheme(.dark)
        }
    }
}

struct ServerStatus: Decodable {
    struct Players: Decodable {
        let online: Int
        let max: Int
    }
    let online: Bool
    let players: Players?
    let version: String?
}

struct HomeView: View {
    @AppStorage("bedrockPort") private var port = 19132
    @State private var status: ServerStatus?
    @State private var loading = false
    @State private var sheet: Panel?
    @State private var message = ""
    @State private var showMessage = false
    @State private var copied = false
    @Environment(\.openURL) private var openURL

    enum Panel: String, Identifiable {
        case admin, settings
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("KÜNEFECRAFT")
                                .font(.system(size: 25, weight: .black, design: .rounded))
                                .foregroundStyle(gold)

                            Text("OYUNCU MERKEZİ")
                                .font(.caption2.weight(.semibold))
                                .tracking(3)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            sheet = .settings
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.title2)
                                .frame(width: 48, height: 48)
                                .background(surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .accessibilityLabel("Ayarlar")
                    }

                    VStack(spacing: 10) {
                        KunefeScene()
                            .frame(height: 270)
                            .accessibilityLabel("Dönen üç boyutlu künefe")

                        Text("Macerana lezzet kat!")
                            .font(.title2.bold())

                        Text("KünefeCraft dünyasına hoş geldin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 8)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Circle()
                                .fill(status?.online == true ? green : .gray)
                                .frame(width: 9, height: 9)

                            Text(loading ? "Kontrol ediliyor" : status.map {
                                $0.online ? "Sunucu çevrim içi" : "Sunucu yanıt vermiyor"
                            } ?? "Durum bilinmiyor")
                            .font(.subheadline.weight(.semibold))

                            Spacer()

                            Button {
                                Task { await refresh() }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .frame(width: 44, height: 44)
                            }
                            .disabled(loading)
                            .accessibilityLabel("Sunucu durumunu yenile")
                        }

                        HStack {
                            Label(
                                status?.players.map {
                                    "\($0.online)/\($0.max)"
                                } ?? "—",
                                systemImage: "person.2"
                            )

                            Spacer()

                            Text(status?.version ?? "Bedrock")
                                .lineLimit(1)
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        HStack {
                            Text("\(host):\(port)")
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)

                            Spacer()

                            Button {
                                UIPasteboard.general.string = "\(host):\(port)"
                                copied = true
                            } label: {
                                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Sunucu adresini kopyala")
                        }
                    }
                    .padding(16)
                    .background(surface, in: RoundedRectangle(cornerRadius: 20))

                    Button(action: play) {
                        Label("OYNA", systemImage: "play.fill")
                            .font(.title3.weight(.heavy))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .foregroundStyle(.black)
                            .background(gold, in: RoundedRectangle(cornerRadius: 18))
                    }

                    Text("Minecraft Bedrock kurulu olmalıdır.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        tile("Web sitesi", "globe") {
                            openURL(website)
                        }

                        tile("Admin paneli", "shield.lefthalf.filled") {
                            sheet = .admin
                        }
                    }

                    Text("Bağımsız sunucu yardımcısı • v1.0")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
                .padding(20)
            }
            .background(appBackground)
            .toolbar(.hidden, for: .navigationBar)
            .task(id: port) {
                await refresh()
            }
            .sheet(item: $sheet) { panel in
                NavigationStack {
                    if panel == .admin {
                        AdminView()
                    } else {
                        SettingsView(port: $port)
                    }
                }
                .preferredColorScheme(.dark)
            }
            .alert("Minecraft bağlantısı", isPresented: $showMessage) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(message)
            }
        }
    }

    func tile(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(gold)

                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(surface, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    @MainActor func refresh() async {
        loading = true
        status = nil

        let checkedPort = port

        defer {
            if checkedPort == port {
                loading = false
            }
        }

        do {
            let url = URL(string: "https://api.mcsrvstat.us/bedrock/3/\(host):\(checkedPort)")!
            var request = URLRequest(url: url)
            request.timeoutInterval = 12

            let (data, response) = try await URLSession.shared.data(for: request)

            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                return
            }

            let result = try JSONDecoder().decode(ServerStatus.self, from: data)

            if !Task.isCancelled && checkedPort == port {
                status = result
            }
        } catch {
            if checkedPort == port {
                status = nil
            }
        }
    }

    func play() {
        UIPasteboard.general.string = "\(host):\(port)"

        var parts = URLComponents(string: "minecraft://connect")!

        parts.queryItems = [
            URLQueryItem(name: "serverUrl", value: host),
            URLQueryItem(name: "serverPort", value: String(port))
        ]

        guard let url = parts.url else {
            return
        }

        openURL(url) { accepted in
            if !accepted {
                DispatchQueue.main.async {
                    message = "Minecraft açılamadı. Bedrock Edition'ı yükle. Sunucu adresi panoya kopyalandı; Oyna > Sunucular bölümünden elle ekleyebilirsin."
                    showMessage = true
                }
            }
        }
    }
}

struct SettingsView: View {
    @Binding var port: Int
    @State private var input = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Sunucu") {
                LabeledContent("Adres", value: host)
                    .textSelection(.enabled)

                TextField("Bedrock portu", text: $input)
                    .keyboardType(.numberPad)

                Button("Portu kaydet") {
                    if let value = Int(input), (1...65535).contains(value) {
                        port = value
                        dismiss()
                    }
                }
                .disabled(!(Int(input).map {
                    (1...65535).contains($0)
                } ?? false))

                Button("Varsayılan port: 19132") {
                    input = "19132"
                }

                Text("19132 varsayılandır; KünefeCraft'ın gerçek Bedrock portu doğrulanmalıdır.")
                    .font(.caption)
            }

            Section("Bağlantı") {
                Text("Otomatik giriş çalışmazsa Minecraft > Oyna > Sunucular bölümünden adresi ve portu elle ekle.")

                Text("Sunucu durumu mcsrvstat.us hizmetinden alınır. Sonuç önbelleğe alınmış olabilir.")
                    .font(.caption)

                Link("KünefeCraft web sitesi", destination: website)
            }
        }
        .navigationTitle("Ayarlar")
        .onAppear {
            input = String(port)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Kapat") {
                    dismiss()
                }
            }
        }
    }
}

struct KunefeScene: UIViewRepresentable {
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.scene = makeScene()
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.antialiasingMode = .multisampling4X
        view.isPlaying = true
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeScene() -> SCNScene {
        let scene = SCNScene()
        let root = SCNNode()
        scene.rootNode.addChildNode(root)

        func material(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, metal: CGFloat = 0) -> SCNMaterial {
            let m = SCNMaterial()
            m.diffuse.contents = UIColor(red: r, green: g, blue: b, alpha: 1)
            m.lightingModel = .physicallyBased
            m.roughness.contents = 0.78
            m.metalness.contents = metal
            return m
        }

        let dirt = material(0.30, 0.16, 0.08)
        let grass = material(0.33, 0.50, 0.15)
        let edge = material(0.49, 0.56, 0.20)
        let tray = material(0.60, 0.35, 0.15, metal: 0.6)

        let pastry = [
            material(0.92, 0.46, 0.07),
            material(1, 0.69, 0.17),
            material(0.73, 0.30, 0.04),
            material(0.98, 0.57, 0.10)
        ]

        let nut = [
            material(0.42, 0.65, 0.16),
            material(0.72, 0.77, 0.30),
            material(0.23, 0.39, 0.09)
        ]

        func box(
            _ w: CGFloat,
            _ h: CGFloat,
            _ l: CGFloat,
            _ x: Float,
            _ y: Float,
            _ z: Float,
            _ mat: SCNMaterial
        ) {
            let shape = SCNBox(
                width: w,
                height: h,
                length: l,
                chamferRadius: 0.012
            )

            shape.materials = [mat]

            let n = SCNNode(geometry: shape)
            n.position = SCNVector3(x, y, z)
            root.addChildNode(n)
        }

        box(2.6, 0.68, 2.6, 0, -0.46, 0, dirt)
        box(2.63, 0.17, 2.63, 0, -0.04, 0, grass)

        for i in 0..<8 {
            for j in 0..<8 {
                if (i + j * 3) % 4 == 0 {
                    box(
                        0.30, 0.035, 0.30,
                        Float(i) * 0.32 - 1.12,
                        0.067,
                        Float(j) * 0.32 - 1.12,
                        edge
                    )
                }
            }
        }

        let pan = SCNCylinder(radius: 1.14, height: 0.15)
        pan.materials = [tray]

        let pn = SCNNode(geometry: pan)
        pn.position.y = 0.19
        root.addChildNode(pn)

        for i in -7...7 {
            for j in -7...7 where i * i + j * j <= 48 {
                let k = abs(i * 31 + j * 17) % 4
                let y = Float(abs(i * 7 + j * 13) % 4) * 0.018

                box(
                    0.145,
                    0.31 + CGFloat(y),
                    0.145,
                    Float(i) * 0.145,
                    0.41 + y / 2,
                    Float(j) * 0.145,
                    pastry[k]
                )

                if abs(i * 11 + j * 5) % 5 == 0 {
                    box(
                        0.08, 0.06, 0.10,
                        Float(i) * 0.145,
                        0.61 + y,
                        Float(j) * 0.145,
                        nut[k % 3]
                    )
                }
            }
        }

        root.runAction(
            .repeatForever(
                .rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 15)
            )
        )

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.usesOrthographicProjection = true
        camera.camera?.orthographicScale = 4.4
        camera.position = SCNVector3(4, 3.3, 6)
        camera.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(camera)

        let light = SCNNode()
        light.light = SCNLight()
        light.light?.type = .omni
        light.light?.intensity = 1500
        light.position = SCNVector3(1, 5, 4)
        scene.rootNode.addChildNode(light)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 650
        fill.light?.color = UIColor(white: 0.85, alpha: 1)
        scene.rootNode.addChildNode(fill)

        return scene
    }
}
