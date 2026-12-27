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
        let entradas = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(entradas.count, 2)
        XCTAssertEqual(entradas[0].nombre, "Canal de prueba")
        XCTAssertEqual(entradas[0].grupo, "Cine")
        XCTAssertEqual(entradas[0].logo, "https://ejemplo.test/logo.png")
        XCTAssertEqual(entradas[0].url, "https://ejemplo.test/directo/1.m3u8")
        XCTAssertEqual(AnalizadorM3U.categorias(de: AnalizadorM3U.canales(de: texto)).map(\.nombre), ["Cine"])
    }

    func testIgnoraComentariosYLineasVacias() {
        let entradas = AnalizadorM3U.analizar("#EXTM3U\n\n#EXTVLCOPT:http-user-agent=VLC\n")
        XCTAssertTrue(entradas.isEmpty)
    }

    func testNombreConComa() {
        let texto = """
        #EXTINF:-1,Noticias, edición tarde
        https://ejemplo.test/n.ts
        """
        let entradas = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(entradas.first?.nombre, "Noticias, edición tarde")
    }

    func testComaDentroDeAtributoEntrecomillado() {
        let texto = """
        #EXTINF:-1 group-title="Cine, estrenos",Canal con grupo
        https://ejemplo.test/c.ts
        """
        let entradas = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(entradas.first?.nombre, "Canal con grupo")
        XCTAssertEqual(entradas.first?.grupo, "Cine, estrenos")
    }

    func testAtributosSinComillasYBom() {
        let texto = "\u{FEFF}#EXTM3U\r\n#EXTINF:-1 tvg-logo=https://ejemplo.test/a.png group-title=Deportes,Arena\r\nhttps://ejemplo.test/a.ts\r\n"
        let entradas = AnalizadorM3U.analizar(texto)
        XCTAssertEqual(entradas.first?.nombre, "Arena")
        XCTAssertEqual(entradas.first?.grupo, "Deportes")
        XCTAssertEqual(entradas.first?.logo, "https://ejemplo.test/a.png")
    }
}
