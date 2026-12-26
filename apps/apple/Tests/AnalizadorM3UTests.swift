import XCTest
@testable import TotalPlayer

final class AnalizadorM3UTests: XCTestCase {
    func testLeeNombreGrupoYDireccion() {
        let texto = """
        #EXTM3U
        #EXTINF:-1 tvg-id="demo.1" tvg-logo="https://ejemplo.test/logo.png" group-title="Cine",Canal de prueba
        https://ejemplo.test/directo/1.m3u8
        #EXTINF:-1 group-title="Cine",Otro canal
        https://ejemplo.test/directo/2.m3u8
        """
        let canales = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(canales.count, 2)
        XCTAssertEqual(canales[0].nombre, "Canal de prueba")
        XCTAssertEqual(canales[0].categoriaId, "Cine")
        XCTAssertEqual(canales[0].logo, "https://ejemplo.test/logo.png")
        XCTAssertEqual(canales[0].urlPropia, "https://ejemplo.test/directo/1.m3u8")
        XCTAssertEqual(AnalizadorM3U.categorias(de: canales).map(\.nombre), ["Cine"])
    }

    func testIgnoraComentariosYLineasVacias() {
        let canales = AnalizadorM3U.analizar("#EXTM3U\n\n#EXTVLCOPT:http-user-agent=VLC\n")
        XCTAssertTrue(canales.isEmpty)
    }

    func testNombreConComa() {
        let texto = """
        #EXTINF:-1,Noticias, edición tarde
        https://ejemplo.test/n.ts
        """
        let canales = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(canales.first?.nombre, "Noticias, edición tarde")
    }

    func testComaDentroDeAtributoEntrecomillado() {
        let texto = """
        #EXTINF:-1 group-title="Cine, estrenos",Canal con grupo
        https://ejemplo.test/c.ts
        """
        let canales = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(canales.first?.nombre, "Canal con grupo")
        XCTAssertEqual(canales.first?.categoriaId, "Cine, estrenos")
    }
}
