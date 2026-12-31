import SwiftUI

struct YarnColor: Identifiable, Hashable {
    let code: String
    let name: String
    let color: Color
    var id: String { code }
}

enum Palette {
    static let all: [String: YarnColor] = [
        "R": .init(code: "R", name: "红色", color: Color(red: 0.92, green: 0.25, blue: 0.30)),
        "O": .init(code: "O", name: "橙色", color: Color(red: 0.98, green: 0.55, blue: 0.20)),
        "Y": .init(code: "Y", name: "黄色", color: Color(red: 0.99, green: 0.80, blue: 0.20)),
        "G": .init(code: "G", name: "绿色", color: Color(red: 0.30, green: 0.75, blue: 0.38)),
        "B": .init(code: "B", name: "蓝色", color: Color(red: 0.25, green: 0.55, blue: 0.95)),
        "C": .init(code: "C", name: "青色", color: Color(red: 0.20, green: 0.85, blue: 0.85)),
        "P": .init(code: "P", name: "粉色", color: Color(red: 0.98, green: 0.55, blue: 0.75)),
        "W": .init(code: "W", name: "白色", color: Color(red: 0.97, green: 0.95, blue: 0.90)),
        "D": .init(code: "D", name: "棕色", color: Color(red: 0.55, green: 0.36, blue: 0.22))
    ]
    static func yarn(_ code: String) -> YarnColor {
        all[code] ?? .init(code: code, name: code, color: .gray)
    }
}

struct Level: Identifiable {
    let index: Int
    let name: String
    let rows: [String]
    var id: Int { index }
    var colorCodes: [String] {
        Array(Set(rows.joined().map(String.init)).subtracting(["."])).sorted()
    }
    /// 难度递增：前期槽位够用，后期比颜色数少 1，单次抽的格子也变少
    var slots: Int {
        if index < 6 { return max(2, colorCodes.count) }
        return max(2, colorCodes.count - 1)
    }
    var pullChunk: Int {
        if index < 6 { return 9 }
        if index < 14 { return 7 }
        return 6
    }
}

enum Levels {
    /// 24 个手工图案 + 程序生成变体（换色/镜像/组合），共 100 关
    static let all: [Level] = {
        var levels = raw.enumerated().map {
            Level(index: $0.offset, name: $0.element.0, rows: $0.element.1)
        }
        let palettes: [[String: String]] = [
            ["R":"B","B":"R","Y":"P","P":"Y","G":"C","C":"G","O":"R","W":"Y","D":"B"],
            ["R":"P","P":"C","Y":"G","G":"Y","B":"O","O":"B","C":"R","W":"W","D":"D"],
            ["R":"G","G":"R","Y":"B","B":"Y","P":"O","O":"P","C":"P","W":"C","D":"O"],
            ["R":"O","O":"C","Y":"R","G":"B","B":"G","P":"R","C":"Y","W":"P","D":"G"]
        ]
        var round = 0
        while levels.count < 100 {
            let palette = palettes[round % palettes.count]
            for (name, rows) in raw {
                if levels.count >= 100 { break }
                var newRows = rows.map { row in
                    String(row.map { ch -> Character in
                        if ch == "." { return "." }
                        return Character(palette[String(ch)] ?? String(ch))
                    })
                }
                if round % 2 == 1 {
                    newRows = newRows.map { String($0.reversed()) }
                }
                levels.append(Level(index: levels.count,
                                    name: "\(name) \(round + 2)",
                                    rows: newRows))
            }
            round += 1
        }
        return levels
    }()

    private static let raw: [(String, [String])] = [
        ("星星", [".....YY.....",".....YY.....","....YYYY....","YYYYYYYYYYYY",".YYYYYYYYYY.","..YYYYYYYY..","...YYYYYY...","..YYY..YYY..",".YYY....YYY.","YY........YY"]),
        ("爱心", ["..RR....RR..",".RRRR..RRRR.","RRWWRRRRRRRR","RWWRRRRRRRRR","RRRRRRRRRRRR",".RRRRRRRRRR.","..RRRRRRRR..","...RRRRRR...","....RRRR....",".....RR....."]),
        ("大树", [".....GG.....","....GGGG....","...GGGGGG...","..GGGGGGGG..",".GGGGGGGGGG.","GGGGGGGGGGGG","....DDDD....","....DDDD....","....DDDD....","...DDDDDD..."]),
        ("宝石", ["..CCCCCCCC..",".CWWCCCCCCC.","CCCCCCCCCCCC",".CCCCCCCCCC.","..CCCCCCCC..","...CCCCCC...","....CCCC....",".....CC....."]),
        ("蝴蝶", ["PP...BB...PP","PPP..BB..PPP","PPPP.BB.PPPP",".PPPBBBPPP..","..PPBBBPP...",".PPPBBBPPP..","PPPP.BB.PPPP","PPP..BB..PPP","PP...BB...PP"]),
        ("小猫", ["OO........OO","OOO......OOO","OOOOOOOOOOOO","OWWOOOOOOWWO","OOOOOOOOOOOO","OOOOPPPPOOOO","OOOOOOOOOOOO",".OOOOOOOOOO.","..OO.OO.OO.."]),
        ("花朵", ["....PPPP....","...PPPPPP...","..PPYYYYPP..","..PYYYYYYP..","..PPYYYYPP..","...PPPPPP...",".....GG.....","..G..GG..G..","...GGGGGG...",".....GG....."]),
        ("小鱼", ["....BBBB....","..BBBBBBBB..",".BBWBBBBBBB.","BBBBBBBBBBBO","BBBBBBBBBOOO",".BBBBBBBB...","..BBBBBB....","....BBBB...."]),
        ("冰淇淋", ["....PPPP....","...PPPPPP...","..PPWPPPPP..","..PPPPPPPP..","...PPPPPP...","....OOOO....","...OOOOOO...","....OOOO....",".....OO.....",".....OO....."]),
        ("气球", ["...RRRRRR...","..RRWRRRRR..",".RRRRRRRRRR.",".RRRRRRRRRR.","..RRRRRRRR..","...RRRRRR...",".....RR.....",".....BB.....","....B.......",".....B......","......B....."]),
        ("小熊", ["DD........DD","DDDD....DDDD",".DDDDDDDDDD.",".DWWDDDDWWD.",".DDDDDDDDDD.","..DDPPPPDD..","..DDDDDDDD..","...DDDDDD..."]),
        ("苹果", [".....GG.....","....GG......","...DDDD.....","..RRRRRRRR..",".RRWRRRRRRR.","RRRRRRRRRRRR","RRRRRRRRRRRR","RRRRRRRRRRRR",".RRRRRRRRRR.","..RRRRRRRR..","...RR..RR..."]),
        ("小房子", [".....RR.....","....RRRR....","...RRRRRR...","..RRRRRRRR..",".RRRRRRRRRR.","..WWWWWWWW..","..WWBBWWWW..","..WWBBWWDD..","..WWWWWWDD..","..WWWWWWDD.."]),
        ("蘑菇", ["...RRRRRR...","..RWWRRWWR..",".RRRRRRRRRR.","RRWRRRRRWRRR","RRRRRRRRRRRR","....WWWW....","....WPPW....","....WWWW....","...WWWWWW..."]),
        ("太阳", ["Y....YY....Y",".Y..YYYY..Y.","....YYYY....","..YYOOOOYY..",".YYOOOOOOYY.","YYOOOWWOOOYY",".YYOOOOOOYY.","..YYOOOOYY..","....YYYY....",".Y..YYYY..Y.","Y....YY....Y"]),
        ("帆船", [".....WW.....","....WWWW....","....WWWW....","...WWWWWW...","...WWWWWW...","..WWWWWWWW..",".....DD.....",".DDDDDDDDDD.","..DDDDDDDD..","...DDDDDD...","..CCCCCCCC.."]),
        ("青蛙", ["..GG....GG..",".GWWG..GWWG.",".GBBG..GBBG.","..GGGGGGGG..",".GGGGGGGGGG.","GGGGPPPPGGGG","GGGGGGGGGGGG",".GGGGGGGGGG.","..GG....GG.."]),
        ("皇冠", ["Y..Y....Y..Y","YY.YY..YY.YY","YYYYYYYYYYYY","YYRYYYYYYRYY","YYYYBBBBYYYY","YYYYYYYYYYYY",".YYYYYYYYYY."]),
        ("雪人", ["....WWWW....","...WWWWWW...","...WBWWBW...","...WWOOOW...","....WWWW....","..WWWWWWWW..",".WWWWRRWWWW.",".WWWWWWWWWW.","..WWWWWWWW..","...WWWWWW..."]),
        ("纸杯蛋糕", [".....RR.....","....PPPP....","...PPPPPP...","..PPPPPPPP..",".WWWWWWWWWW.","..OOOOOOOO..","..O.O..O.O..","..OOOOOOOO..","...OOOOOO..."]),
        ("火箭", [".....RR.....","....RRRR....","....WWWW....","...WWBBWW...","...WWWWWW...","...WWWWWW...","..RWWWWWWR..",".RRWWWWWWRR.",".RRRYYYYRRR.","....YYYY....",".....YY....."]),
        ("猫头鹰", ["BB........BB","BBBBBBBBBBBB","BWWBBBBBBWWB","BWBBBBBBBBWB","BBBBYYYYBBBB",".BBBBBBBBBB.",".BPBBBBBBPB.","..BBBBBBBB..","...YY..YY..."]),
        ("披萨", ["..OOOOOOOO..",".OYYYYYYYYO.","OYRRYYYYRYYO","OYYYYGGYYYYO","OYYRYYYYYYYO","OYYYYYYRYYYO",".OYYYYYYYYO.","..OOOOOOOO.."]),
        ("彩虹", ["...RRRRRR...","..RROOOORR..",".RROYYYYORR.","RROYGGGGYORR","ROYGBBBBGYOR","OYGBPPPPBGYO","YGBPPPPPPBGY"])
    ]
}
