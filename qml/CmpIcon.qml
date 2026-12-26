import QtQuick 2.15

// 全部图标由本文件用 Canvas 2D 线条自绘，不引入任何图标字体/图片资源，
// 也不复制第三方图标路径数据。坐标是 0..1 的归一化比例，随 size 缩放。
Canvas {
    id: root
    property string name: "music"
    property color color: T.inkSub
    property real size: 18
    property real lw: 1.45
    width: size
    height: size
    onColorChanged: requestPaint()
    onNameChanged: requestPaint()
    onSizeChanged: requestPaint()

    function seg(c, a) {
        c.beginPath()
        c.moveTo(a[0] * width, a[1] * height)
        for (var i = 2; i < a.length; i += 2) c.lineTo(a[i] * width, a[i + 1] * height)
        c.stroke()
    }
    function box(c, x, y, w, h) { seg(c, [x, y, x + w, y, x + w, y + h, x, y + h, x, y]) }
    function dot(c, x, y, r) {
        c.beginPath(); c.arc(x * width, y * height, r * width, 0, Math.PI * 2); c.stroke()
    }
    function bar(c, x, y1, y2) { seg(c, [x, y1, x, y2]) }

    onPaint: {
        var c = getContext("2d")
        if (!c) return
        var w = width, h = height
        c.clearRect(0, 0, w, h)
        c.strokeStyle = color
        c.lineWidth = Math.min(3, Math.max(1, lw * w / 18))
        c.lineCap = "round"
        c.lineJoin = "round"
        switch (name) {
        case "music":     dot(c, .33, .74, .16); seg(c, [.47, .74, .47, .20, .82, .12, .82, .42, .47, .50]); break
        case "album":     dot(c, .5, .5, .38); dot(c, .5, .5, .09); break
        case "artist":    dot(c, .5, .32, .17); seg(c, [.18, .84, .18, .70, .30, .57, .70, .57, .82, .70, .82, .84]); break
        case "folder":    seg(c, [.12, .28, .12, .82, .88, .82, .88, .36, .46, .36, .42, .28, .12, .28]); break
        case "library":   box(c, .14, .18, .72, .64); bar(c, .34, .18, .82); bar(c, .56, .18, .82); break
        case "settings":  dot(c, .5, .5, .20); dot(c, .5, .5, .34);
                          bar(c, .5, .06, .16); bar(c, .5, .84, .94); bar(c, .06, .5, .16); bar(c, .84, .5, .94);
                          seg(c, [.18, .18, .30, .30]); seg(c, [.70, .70, .82, .82]);
                          seg(c, [.82, .18, .70, .30]); seg(c, [.30, .70, .18, .82]); break
        case "playlist":  seg(c, [.14, .24, .66, .24]); seg(c, [.14, .44, .66, .44]);
                          seg(c, [.14, .64, .46, .64]); bar(c, .80, .64, .84); seg(c, [.68, .74, .92, .74]); break
        case "extension": box(c, .14, .14, .72, .72); dot(c, .38, .30, .10); dot(c, .66, .70, .10); break
        case "search":    dot(c, .42, .42, .28); seg(c, [.63, .63, .88, .88]); break
        case "sidebar":   box(c, .12, .16, .76, .68); bar(c, .38, .16, .84); break
        case "fullscreen":seg(c, [.14, .34, .14, .14, .38, .14]); seg(c, [.62, .14, .86, .14, .86, .34]);
                          seg(c, [.86, .66, .86, .86, .62, .86]); seg(c, [.38, .86, .14, .86, .14, .66]); break
        case "minimize":  seg(c, [.18, .5, .82, .5]); break
        case "maximize":  box(c, .20, .20, .60, .60); break
        case "close":     seg(c, [.24, .24, .76, .76]); seg(c, [.76, .24, .24, .76]); break
        case "back":      seg(c, [.82, .5, .20, .5]); seg(c, [.42, .26, .20, .5, .42, .74]); break
        case "chevron":   seg(c, [.40, .24, .66, .5, .40, .76]); break
        case "sparkle":   seg(c, [.5, .08, .58, .42, .92, .5, .58, .58, .5, .92, .42, .58, .08, .5, .42, .42, .5, .08]); break
        case "palette":   dot(c, .5, .5, .38); dot(c, .34, .36, .05); dot(c, .62, .32, .05); dot(c, .66, .62, .05); break
        case "lyrics":    box(c, .14, .20, .72, .60); seg(c, [.26, .40, .62, .40]); seg(c, [.26, .56, .72, .56]); break
        case "engine":    bar(c, .20, .38, .62); bar(c, .36, .24, .76); bar(c, .52, .34, .66); bar(c, .68, .20, .80); bar(c, .84, .40, .60); break
        case "tag":       seg(c, [.14, .18, .54, .18, .86, .50, .86, .82, .46, .82, .14, .50, .14, .18]); dot(c, .38, .36, .05); break
        case "keyboard":  box(c, .10, .28, .80, .44); bar(c, .28, .28, .72); bar(c, .50, .28, .72); bar(c, .72, .28, .72);
                          seg(c, [.20, .50, .80, .50]); break
        case "language":  dot(c, .5, .5, .38); seg(c, [.12, .5, .88, .5]);
                          seg(c, [.5, .12, .5, .88]); seg(c, [.24, .24, .76, .76]); seg(c, [.76, .24, .24, .76]); break
        case "a11y":      dot(c, .5, .18, .09); seg(c, [.20, .40, .80, .40]); seg(c, [.5, .40, .5, .82]);
                          seg(c, [.5, .82, .28, .94]); seg(c, [.5, .82, .72, .94]); break
        case "lab":       seg(c, [.38, .14, .38, .44, .18, .84, .82, .84, .62, .44, .62, .14]);
                          seg(c, [.26, .64, .74, .64]); break
        case "apps":      for (var i = 0; i < 3; i++) for (var j = 0; j < 3; j++)
                              box(c, .14 + j * .30, .14 + i * .30, .18, .18); break
        case "refresh":   dot(c, .5, .5, .30); seg(c, [.5, .20, .5, .34]); seg(c, [.72, .34, .78, .20, .64, .20]); break
        case "play":      seg(c, [.30, .18, .30, .82, .82, .5, .30, .18]); break
        case "pause":     bar(c, .34, .20, .80); bar(c, .66, .20, .80); break
        case "prev":      seg(c, [.30, .24, .30, .76, .76, .5, .30, .24]); bar(c, .22, .20, .80); break
        case "next":      seg(c, [.70, .24, .70, .76, .24, .5, .70, .24]); bar(c, .78, .20, .80); break
        case "repeat":    seg(c, [.18, .36, .82, .36, .82, .62, .18, .62, .18, .36]);
                          seg(c, [.70, .24, .84, .36, .70, .48]); break
        case "shuffle":   seg(c, [.14, .28, .36, .28, .64, .72, .86, .72]); seg(c, [.14, .72, .36, .72, .64, .28, .86, .28]);
                          seg(c, [.76, .62, .86, .72, .76, .82]); seg(c, [.76, .18, .86, .28, .76, .38]); break
        case "volume":    seg(c, [.16, .38, .34, .38, .56, .20, .56, .80, .34, .62, .16, .62, .16, .38]);
                          seg(c, [.68, .34, .84, .24]); seg(c, [.68, .50, .88, .50]); seg(c, [.68, .66, .84, .76]); break
        case "delete":    seg(c, [.20, .28, .80, .28]); seg(c, [.30, .28, .34, .84, .66, .84, .70, .28]);
                          bar(c, .42, .42, .68); bar(c, .58, .42, .68); break
        case "check":     seg(c, [.18, .52, .42, .74, .84, .26]); break
        case "sort":      bar(c, .26, .20, .80); bar(c, .50, .28, .80); bar(c, .74, .36, .80); break
        case "swap":      seg(c, [.16, .32, .84, .32]); seg(c, [.16, .68, .84, .68]);
                          seg(c, [.72, .20, .86, .32, .72, .44]); seg(c, [.28, .56, .14, .68, .28, .80]); break
        case "add":       bar(c, .5, .18, .82); seg(c, [.18, .5, .82, .5]); break
        case "info":      dot(c, .5, .5, .38); bar(c, .5, .46, .72); dot(c, .5, .28, .02); break
        default:          box(c, .18, .18, .64, .64)
        }
    }
}
