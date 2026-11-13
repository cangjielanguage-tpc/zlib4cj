import { CompressStreamArkts, DecompressStreamArkts,
    FastAutoDeCompressArkts,
    FastCompressArkts, FastDeCompressArkts } from './zlib4cj_ark'
import { fileIo } from '@kit.CoreFileKit';

const prefixPath = "/data/storage/el2/base/haps/entry/temp/"

function readFileToBuffer(filePath: string): ArrayBuffer {
    const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
    const size = fileIo.statSync(filePath).size;
    const buffer = new ArrayBuffer(size);
    fileIo.readSync(file.fd, buffer);
    fileIo.closeSync(file.fd);
    return buffer;
}

const CJ_ARRAY_SIZE_COMPRESS = 4096;
const CJ_ARRAY_SIZE_UNCOMPRESS = 2048;

export class FastCompress {
    cj_ptr: FastCompressArkts
    writer: fileIo.File
    result: Uint8Array
    inputStr: string
    outStr: string
    public constructor(ptr: FastCompressArkts) {
        this.cj_ptr = ptr
        let name = this.cj_ptr.getRandomString()
        this.inputStr = prefixPath + name
        this.outStr = prefixPath + name + ".temp"
        this.writer = fileIo.openSync(this.inputStr, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
        this.result = new Uint8Array
    }

    public setDict(dict: Uint8Array): void {
        this.cj_ptr.setDictionary(dict)
    }

    public push(data: Uint8Array): boolean {
        fileIo.writeSync(this.writer?.fd, data.buffer); // buffer.from(data.buffer).toString();
        return false
    }

    public setDictionary(dict:ArrayBuffer): void{
        this.cj_ptr.setDictionary(dict)
    }

    public finish(): void {
        try {
            fileIo.closeSync(this.writer?.fd);
            this.cj_ptr.execute()
            let buffer: ArrayBuffer = readFileToBuffer(this.outStr);
            this.result = new Uint8Array(buffer)
        } finally {
            this.cj_ptr.finish()
        }
    }
}

export class FastDecompress {
    cj_ptr: FastDeCompressArkts | FastAutoDeCompressArkts
    writer: fileIo.File
    result: Uint8Array
    inputStr: string
    outStr: string
    public constructor(ptr: FastDeCompressArkts | FastAutoDeCompressArkts) {
        this.cj_ptr = ptr
        let name = this.cj_ptr.getRandomString()
        this.inputStr = prefixPath + name
        this.outStr = prefixPath + name + ".temp"
        this.writer = fileIo.openSync(this.inputStr, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
        this.result = new Uint8Array
    }

    public setDictionary(dict: Uint8Array): void {
        this.cj_ptr.setDictionary(dict)
    }

    public push(data: Uint8Array): boolean {
        fileIo.writeSync(this.writer?.fd, data.buffer); // buffer.from(data.buffer).toString();
        return false
    }

    public finish(): void {
        try {
            fileIo.closeSync(this.writer?.fd);
            this.cj_ptr.execute()
            let buffer: ArrayBuffer = readFileToBuffer(this.outStr);
            this.result = new Uint8Array(buffer)
        } finally {
            this.cj_ptr.finish()
        }
    }

    public getRemaining(): number {
        return this.cj_ptr.getRemaining()
    }
}

export class CompressStream {
    cj_ptr: CompressStreamArkts
    err: number;
    msg: string;
    result: Uint8Array
    resultArr: Uint8Array[]

    public constructor(ptr: CompressStreamArkts) {
        this.cj_ptr = ptr
        this.err = 0
        this.msg = ''
        this.result = new Uint8Array;
        this.resultArr = []
    }

    mergeArrayBuffers(): void {
        let total_size = 0
        for (let index = 0; index < this.resultArr.length; index++) {
            total_size += this.resultArr[index].byteLength;
        }
        this.result = new Uint8Array(total_size);
        let off = 0
        for (let index = 0; index < this.resultArr.length; index++) {
            for (let i = 0; i < this.resultArr[index].byteLength; i++, off++) {
                this.result[off] = this.resultArr[index][i]
            }
        }
    }

    public setDictionary(dict:Uint8Array): void{
        this.cj_ptr.setDictionary(dict)
    }

    public finish(): void {
        this.cj_ptr.flush()
        while (true) {
            let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
            if (temp.byteLength > 0) {
                this.resultArr.push(new Uint8Array(temp).slice())
            } else {
                if (this.cj_ptr.getRemainLength() <= 0) {
                    break
                }
            }
        }
        this.cj_ptr.close()
        while (true) {
            let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
            if (temp.byteLength > 0) {
                this.resultArr.push(new Uint8Array(temp).slice())
            } else {
                if (this.cj_ptr.getRemainLength() <= 0) {
                    break
                }
            }
        }
        this.mergeArrayBuffers()
        this.resultArr = []
        this.cj_ptr.clear()
        this.err = this.cj_ptr.getErrorCode()
    }

    public push(data: Uint8Array): void {
        try {
            if (data.byteLength > CJ_ARRAY_SIZE_COMPRESS) {
                let off = 0
                let end = 0
                while (off < data.byteLength) {
                    end = CJ_ARRAY_SIZE_COMPRESS + off
                    end = end > data.byteLength ? data.byteLength : end
                    this.cj_ptr.write(data.slice(off, end))
                    off = end
                    while (true) {
                        let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
                        if (temp.byteLength > 0) {
                            this.resultArr.push(new Uint8Array(temp).slice())
                        } else {
                            if (this.cj_ptr.getRemainLength() <= 0) {
                                break
                            }
                        }
                    }
                }
            } else {
                this.cj_ptr.write(data)
                while (true) {
                    let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
                    if (temp.byteLength > 0) {
                        this.resultArr.push(new Uint8Array(temp).slice())
                    } else {
                        if (this.cj_ptr.getRemainLength() <= 0) {
                            break
                        }
                    }
                }
            }
        } catch (e) {

        }
        this.err = this.cj_ptr.getErrorCode()
    }
}

export class DecompressStream {
    cj_ptr: DecompressStreamArkts
    public err: number;
    msg: string;
    result: Uint8Array
    resultArr: Uint8Array[]

    public constructor(ptr: DecompressStreamArkts) {
        this.cj_ptr = ptr
        this.err = 0
        this.msg = ''
        this.result = new Uint8Array;
        this.resultArr = []
    }

    mergeArrayBuffers(): void {
        let total_size = 0

        for (let index = 0; index < this.resultArr.length; index++) {
            total_size += this.resultArr[index].byteLength;
        }
        this.result = new Uint8Array(total_size);
        let off = 0
        for (let index = 0; index < this.resultArr.length; index++) {
            for (let i = 0; i < this.resultArr[index].byteLength; i++, off++) {
                this.result[off] = this.resultArr[index][i]
            }
        }
    }

    public setDictionary(dict:ArrayBuffer): void{
        this.cj_ptr.setDictionary(dict)
    }

    public finish(): void {
        this.cj_ptr.flush()
        while (true) {
            let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
            if (temp.byteLength > 0) {
                this.resultArr.push(new Uint8Array(temp).slice())
            } else {
                if (this.cj_ptr.getRemainLength() <= 0) {
                    break
                }
            }
        }
        this.cj_ptr.close()
        while (true) {
            let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
            if (temp.byteLength > 0) {
                this.resultArr.push(new Uint8Array(temp).slice())
            } else {
                if (this.cj_ptr.getRemainLength() <= 0) {
                    break
                }
            }
        }
        this.mergeArrayBuffers()
        this.resultArr = []
        this.cj_ptr.clear()
        this.err = this.cj_ptr.getErrorCode()
    }

    public push(data: Uint8Array): void {
        try {
            if (data.byteLength > CJ_ARRAY_SIZE_UNCOMPRESS) {
                let off = 0
                let end = 0
                while (off < data.byteLength) {
                    end = CJ_ARRAY_SIZE_UNCOMPRESS + off
                    end = end > data.byteLength ? data.byteLength : end
                    this.cj_ptr.write(data.slice(off, end))
                    off = end
                    while (true) {
                        let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
                        if (temp.byteLength > 0) {
                            this.resultArr.push(new Uint8Array(temp).slice())
                        } else {
                            if (this.cj_ptr.getRemainLength() <= 0) {
                                break
                            }
                        }
                    }
                }
            } else {
                this.cj_ptr.write(data)
                while (true) {
                    let temp: ArrayBuffer = this.cj_ptr.getOutputBytes()
                    if (temp.byteLength > 0) {
                        this.resultArr.push(new Uint8Array(temp).slice())
                    } else {
                        if (this.cj_ptr.getRemainLength() <= 0) {
                            break
                        }
                    }
                }
            }
        } catch (e) {

        }
        this.err = this.cj_ptr.getErrorCode()
    }

    public getRemaining(): number {
        return this.cj_ptr.getRemaining()
    }
}
