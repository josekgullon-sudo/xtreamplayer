import Foundation
import Security

/// Secretos del aparato: galleta de sesión, contraseñas y la llave del cupo.
///
/// UserDefaults se copia en claro en las copias del teléfono y en los
/// registros de depuración. Una contraseña de lista o la galleta de un
/// cliente de proveedor no pueden vivir ahí: con ellas se entra en la cuenta.
enum Llavero {
    private static let servicio = "app.totalplayer.llavero"

    static func guardar(_ valor: String, cuenta: String) {
        borrar(cuenta)
        let datos = Data(valor.utf8)
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicio,
            kSecAttrAccount as String: cuenta,
            kSecValueData as String: datos,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(consulta as CFDictionary, nil)
    }

    static func leer(_ cuenta: String) -> String? {
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicio,
            kSecAttrAccount as String: cuenta,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var salida: AnyObject?
        let estado = SecItemCopyMatching(consulta as CFDictionary, &salida)
        guard estado == errSecSuccess, let datos = salida as? Data else { return nil }
        return String(data: datos, encoding: .utf8)
    }

    static func borrar(_ cuenta: String) {
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicio,
            kSecAttrAccount as String: cuenta,
        ]
        SecItemDelete(consulta as CFDictionary)
    }
}
