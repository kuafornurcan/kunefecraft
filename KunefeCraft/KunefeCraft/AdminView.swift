import SwiftUI
import Foundation

struct AdminView: View {
    @AppStorage("adminAPI") private var endpoint = ""
    @State private var username = ""
    @State private var password = ""
    @State private var token: String?
    @State private var busy = false
    @State private var feedback = ""
    @State private var player = ""
    @State private var announcement = ""
    @State private var pending: AdminAction?
    @Environment(\.dismiss) private var dismiss

    struct AdminAction: Identifiable { let action: String; let value: String; let title: String; var id: String { action } }
    struct LoginResponse: Decodable { let token: String }
    struct APIResponse: Decodable { let message: String }
    enum APIError: LocalizedError {
        case invalidURL, rejected(Int)
        var errorDescription: String? { switch self { case .invalidURL: return "Geçerli bir HTTPS API adresi gir."; case .rejected(let code): return "İstek reddedildi (HTTP \(code))." } }
    }
    var body: some View {
        Form {
            if token == nil {
                Section("Yönetici API") {
                    TextField("https://sunucu.example/api", text: $endpoint).textContentType(.URL).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Text("API henüz yapılandırılmadı. Yalnızca kendi yönetim API adresini kullan. Bu alan Minecraft veya site hesabının giriş adresi değildir.").font(.caption)
                }
                Section("Yetkili girişi") {
                    TextField("Kullanıcı adı", text: $username).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Parola", text: $password).textContentType(.password)
                    Button("Giriş yap") { Task { await login() } }.disabled(busy || username.isEmpty || password.isEmpty || endpoint.isEmpty)
                }
            } else {
                Section("Oyuncu yönetimi") {
                    TextField("Oyuncu adı", text: $player).autocorrectionDisabled().textInputAutocapitalization(.never)
                    ForEach([("kick","Oyuncuyu at"),("ban","Banla"),("unban","Banı kaldır")], id: \.0) { item in
                        Button(item.1, role: item.0 == "unban" ? nil : .destructive) { pending = AdminAction(action:item.0,value:player,title:item.1) }.disabled(busy || player.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }
                }
                Section("Duyuru") {
                    TextField("Duyuru metni", text: $announcement, axis:.vertical)
                    Button("Duyuru yayınla") { pending = AdminAction(action:"announce",value:announcement,title:"Duyuru yayınla") }.disabled(busy || announcement.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                }
                Section("Sunucu yönetimi") {
                    ForEach([("start","Başlat"),("stop","Durdur"),("restart","Yeniden başlat"),("maintenance_on","Bakım modunu aç"),("maintenance_off","Bakım modunu kapat")], id: \.0) { item in
                        Button(item.1) { pending = AdminAction(action:item.0,value:"",title:item.1) }.disabled(busy)
                    }
                }
                Button("Oturumu kapat", role:.destructive) { token = nil; password = ""; feedback = "Oturum kapatıldı." }
            }
            if busy { ProgressView() }
            if !feedback.isEmpty { Section("Sonuç") { Text(feedback) } }
        }.navigationTitle("Admin paneli")
            .toolbar { ToolbarItem(placement:.cancellationAction) { Button("Kapat") { token = nil; password = ""; dismiss() } } }
            .confirmationDialog(pending?.title ?? "İşlem", isPresented: Binding(get:{pending != nil},set:{if !$0 { pending = nil }}), titleVisibility:.visible, presenting:pending) { action in
                Button("Onayla",role:.destructive) { Task { await perform(action) } }
                Button("Vazgeç",role:.cancel) { pending = nil }
            } message: { _ in Text("Bu işlem sunucuda uygulanacaktır. Devam etmek istiyor musun?") }
    }
    func request(_ path: String, body: [String:String], bearer: String? = nil) async throws -> Data {
        guard let base = URL(string:endpoint.trimmingCharacters(in:.whitespacesAndNewlines)), base.scheme?.lowercased() == "https", base.host != nil, base.user == nil, base.password == nil, base.query == nil, base.fragment == nil else { throw APIError.invalidURL }
        var req = URLRequest(url:base.appendingPathComponent(path)); req.httpMethod = "POST"; req.timeoutInterval = 15
        req.setValue("application/json",forHTTPHeaderField:"Content-Type")
        if let bearer { req.setValue("Bearer \(bearer)",forHTTPHeaderField:"Authorization") }
        req.httpBody = try JSONEncoder().encode(body)
        let session = URLSession(configuration:.ephemeral,delegate:NoRedirect(),delegateQueue:nil)
        defer { session.finishTasksAndInvalidate() }
        let (data,res) = try await session.data(for:req)
        let code = (res as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw APIError.rejected(code) }
        return data
    }
    @MainActor func login() async {
        busy = true; feedback = ""; defer { busy = false; password = "" }
        do { let data = try await request("login",body:["username":username,"password":password]); let response = try JSONDecoder().decode(LoginResponse.self,from:data); guard !response.token.isEmpty else { feedback = "API geçerli bir oturum döndürmedi."; return }; token = response.token; feedback = "Oturum açıldı." } catch { feedback = error.localizedDescription }
    }
    @MainActor func perform(_ action:AdminAction) async {
        guard let token else { return }; busy = true; feedback = ""; defer { busy = false; pending = nil }
        do { let data = try await request("actions",body:["action":action.action,"value":action.value],bearer:token); let response = try JSONDecoder().decode(APIResponse.self,from:data); feedback = response.message } catch { feedback = error.localizedDescription; if case APIError.rejected(let code) = error, code == 401 || code == 403 { self.token = nil } }
    }
}
final class NoRedirect: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session:URLSession, task:URLSessionTask, willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping @Sendable (URLRequest?) -> Void) { completionHandler(nil) }
}
