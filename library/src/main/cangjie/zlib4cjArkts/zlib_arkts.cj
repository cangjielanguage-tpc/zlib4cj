/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2021-2025. All rights reserved.
 */

package zlib4cj.zlib4cjArkts

import std.io.*
import std.fs.*
import std.time.*
import std.random.*
internal import zlib4cj.*
internal import ohos.ark_interop.*
internal import ohos.ark_interop_helper.*
import ohos.ark_interop_macro.*
import ohos.hilog.*

let random = Random()
func GetRandomString(): String {
    "${DateTime.now().toUnixTimeStamp().toMilliseconds()}${random.nextUInt64()}"
}
let prefixPath = "/data/storage/el2/base/haps/entry/temp/"

@Interop[ArkTS]
public class FastCompressArkts {
    let name: String
    let inputStr: String
    let outStr: String
    let level: Int64
    let memLevel: Int64
    let strategy: Int64
    var buffersize: Int64
    var wrap: Int64
    var dict: ?Array<Byte> = None

    public init(level: Int64, memLevel: Int64, strategy: Int64, buffersize: Int64, wrap: Int64) {
        this.name = GetRandomString()
        this.inputStr = "${prefixPath}${this.name}"
        this.outStr = "${prefixPath}${this.name}.temp"
        this.level = level
        this.memLevel = memLevel
        this.strategy = strategy
        this.buffersize = buffersize
        this.wrap = wrap
    }

    public func getRandomString(): String {
        this.name
    }

    public func setDictionary(dict: Array<Byte>): Unit {
        this.dict = dict
    }

    public func finish(): Unit {
        if (exists(inputStr)) {
            remove(inputStr)
        }
        if (exists(outStr)) {
            remove(outStr)
        }
    }

    public func execute(): Unit {
        try {
            let input = File(inputStr, OpenMode.Read)
            let out_ = File(outStr, OpenMode.ReadWrite)
            zlibCompress(input, out_)
            input.close()
            out_.close()
        } catch (e: Exception) {
            this.finish()
        }
    }

    func zlibCompress(srcFile: File, out: File): Unit {
        var tempBuf: Array<UInt8> = Array<UInt8>(this.buffersize, repeat: 0)
        let compress: CompressOutputStream = match (this.wrap) {
            case 1 => ZlibOutputStream(out, bufferSize: this.buffersize, level: this.level, memLevel: UInt32(this.memLevel), strategy: UInt32(this.strategy))
            case 2 => GzipOutputStream(out, bufferSize: this.buffersize, level: this.level, memLevel: UInt32(this.memLevel), strategy: UInt32(this.strategy))
            case _ => DeflaterOutputStream(out, bufferSize: this.buffersize, level: this.level, memLevel: UInt32(this.memLevel), strategy: UInt32(this.strategy))
        }
        if (let Some(v) <- this.dict) {
            compress.setDictionary(v)
        }
        while (true) {
            var readNum = srcFile.read(tempBuf)
            if (readNum > 0) {
                compress.write(tempBuf[0..readNum])
            } else {
                break
            }
        }
        compress.flush()
        compress.close()
    }
}

@Interop[ArkTS]
public class FastDeCompressArkts {
    let name: String
    let inputStr: String
    let outStr: String
    var wrap: Int64
    var dict: ?Array<Byte> = None
    var remaining: Int64 = 0
    public init(wrap: Int64) {
        this.name = GetRandomString()
        this.inputStr = "${prefixPath}${this.name}"
        this.outStr = "${prefixPath}${this.name}.temp"
        this.wrap = wrap
    }

    public func getRandomString(): String {
        this.name
    }

    public func finish(): Unit {
        if (exists(inputStr)) {
            remove(inputStr)
        }
        if (exists(outStr)) {
            remove(outStr)
        }
    }

    public func setDictionary(dict: Array<Byte>): Unit {
        this.dict = dict
    }

    public func execute(): Unit {
        try {
            let input = File(inputStr, OpenMode.Read)
            let out_ = File(outStr, OpenMode.ReadWrite)
            zlibUncompress(input, out_)
            input.close()
            out_.close()
        } catch (e: Exception) {
            this.finish()
        }
    }

    func zlibUncompress(srcFile: File, out: File): Unit {
        var tempBuf: Array<UInt8> = Array<UInt8>(1024, repeat: 0)
        let decompress: InflaterOutputStream = match (this.wrap) {
            case 1 => UnZlibOutputStream(out)
            case 2 => GunzipOutputStream(out)
            case _ => InflaterOutputStream(out)
        }
        if (let Some(v) <- this.dict) {
            decompress.setDictionary(v)
        }
        while (true) {
            var readNum = srcFile.read(tempBuf)
            if (readNum > 0) {
                decompress.write(tempBuf[0..readNum])
            } else {
                break
            }
        }
        decompress.flush()
        decompress.close()
        this.remaining = decompress.getRemaining()
    }

    public func getRemaining(): Int64 {
        this.remaining
    }
}

@Interop[ArkTS]
public class FastAutoDeCompressArkts {
    let name: String
    let inputStr: String
    let outStr: String
    var dict: ?Array<Byte> = None
    var remaining: Int64 = 0
    public init() {
        this.name = GetRandomString()
        this.inputStr = "${prefixPath}${this.name}"
        this.outStr = "${prefixPath}${this.name}.temp"
    }

    public func getRandomString(): String {
        this.name
    }

    public func finish(): Unit {
        if (exists(inputStr)) {
            remove(inputStr)
        }
        if (exists(outStr)) {
            remove(outStr)
        }
    }

    public func setDictionary(dict: Array<Byte>): Unit {
        this.dict = dict
    }

    public func execute(): Unit {
        try {
            let input = File(inputStr, OpenMode.Read)
            let out_ = File(outStr, OpenMode.ReadWrite)
            zlibUncompress(input, out_)
            input.close()
            out_.close()
        } catch (e: Exception) {
            this.finish()
        }
    }

    func zlibUncompress(srcFile: File, out: File): Unit {
        var tempBuf: Array<UInt8> = Array<UInt8>(1024, repeat: 0)
        let decompress: AutoDecompressOutputStream = AutoDecompressOutputStream(out)
        if (let Some(v) <- this.dict) {
            decompress.setDictionary(v)
        }
        while (true) {
            var readNum = srcFile.read(tempBuf)
            if (readNum > 0) {
                decompress.write(tempBuf[0..readNum])
            } else {
                break
            }
        }
        decompress.flush()
        decompress.close()
        this.remaining = decompress.getRemaining()
    }

    public func getRemaining(): Int64 {
        this.remaining
    }
}


@Interop[ArkTS]
public class CompressStreamArkts {
    let out_ = ByteBuffer()
    let in_: CompressOutputStream
    var tempArray: Array<Byte> = Array<Byte>(4096, repeat: 0)
    public init(level: Int64, memLevel: Int64, strategy: Int64, buffersize: Int64, wrap: Int64) {
        this.in_ = match (wrap) {
            case 1 => ZlibOutputStream(out_, bufferSize: buffersize, level: level, memLevel: UInt32(memLevel), strategy: UInt32(strategy))
            case 2 => GzipOutputStream(out_, bufferSize: buffersize, level: level, memLevel: UInt32(memLevel), strategy: UInt32(strategy))
            case _ => DeflaterOutputStream(out_, bufferSize: buffersize, level: level, memLevel: UInt32(memLevel), strategy: UInt32(strategy))
        }
    }

    public func setDictionary(dict: Array<Byte>): Unit {
        this.in_.setDictionary(dict.toArray())
    }

    public func write(inBuf: Array<Byte>): Unit {
        this.in_.write(inBuf.toArray())  // 一定要toArray, 否则数据copy错误
    }

    public func getOutputBytes(): Array<Byte> {
        if (this.out_.remainLength == 0) {
            this.out_.clear()
            return []
        }
        let read = this.out_.read(tempArray)
        return if (read == 0) {
            []
        } else if (read == 8192)  {
            tempArray
        } else {
            tempArray[..read].toArray()  // 一定要toArray, 否则数据copy错误
        }
    }

    public func getRemainLength(): Int64 {
        return this.out_.remainLength
    }

    public func getErrorCode(): Int32 {
        return this.in_.getErrorCode()
    }

    public func getOutputAllBytes(): Array<Byte> {
        readToEnd(this.out_)
    }

    public func flush(): Unit {
        this.in_.flush()
    }

    public func close(): Unit {
        this.in_.close()
    }

    public func clear(): Unit {
        this.out_.clear()
    }
}

@Interop[ArkTS]
public class DecompressStreamArkts {
    let out_ = ByteBuffer()
    let in_: InflaterOutputStream
    var tempArray: Array<Byte> = Array<Byte>(8192, repeat: 0)
    public init(wrap: Int64) {
        this.in_ = match(wrap) {
            case 1 => UnZlibOutputStream(out_)
            case 2 => GunzipOutputStream(out_)
            case _ => InflaterOutputStream(out_)
        }
    }

    public func setDictionary(dict: Array<Byte>): Unit {
        this.in_.setDictionary(dict.toArray())
    }

    public func write(inBuf: Array<Byte>): Unit {
        this.in_.write(inBuf.toArray())  // 一定要toArray, 否则数据copy错误
    }

    public func getOutputBytes(): Array<Byte> {  // TODO 可优化地方
        if (this.out_.remainLength == 0) {
            this.out_.clear()
            return []
        }
        let read = this.out_.read(tempArray)
        return if (read == 0) {
            []
        } else if (read == 8192)  {
            tempArray
        } else {
            tempArray[..read].toArray()  // 一定要toArray, 否则数据copy错误
        }
    }

    public func getRemainLength(): Int64 {
        let len = this.out_.remainLength
        if (len <= 0) {
            this.out_.clear()
        }
        return len
    }

    public func getOutputAllBytes(): Array<Byte> {
        readToEnd(this.out_)
    }

    public func getRemaining(): Int64 {
        this.in_.getRemaining()
    }

    public func getErrorCode(): Int32 {
        return this.in_.getErrorCode()
    }

    public func flush(): Unit {
        this.in_.flush()
    }

    public func close(): Unit {
        this.in_.close()
    }

    public func clear(): Unit {
        this.out_.clear()
    }
}

