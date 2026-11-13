export declare class FastUnZlibInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastUnGzipInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastInflaterInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastUnZlibOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastUnGzipOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastInflaterOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastZlibInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastGzipInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastDeflaterInputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastZlibOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastGzipOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastDeflaterOutputStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastUnZlibStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastZlibStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastDeflateStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastGzipStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastInflateStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class FastUnGzipStreamToArkts {
    getRandomString(): string
    finish(): void
    execute(): void
}

export declare class SlowUnGzipStreamToArkts {
    write(inBuf: ArrayBuffer): void
    getOutputBytes(): ArrayBuffer
    getRemainLength(): number
    getOutputAllBytes(): ArrayBuffer
    flush(): void
    close(): void
    clear(): void
}

export declare class SlowGzipStreamToArkts {
    write(inBuf: ArrayBuffer): void
    getOutputBytes(): ArrayBuffer
    getRemainLength(): number
    getOutputAllBytes(): ArrayBuffer
    flush(): void
    close(): void
    clear(): void
}

export declare class UnZlibInputStreamToArkts {
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer): ArrayBuffer
    close(): void
}

export declare class UnGzipInputStreamToArkts {
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer): ArrayBuffer
    close(): void
}

export declare class InflaterInputStreamToArkts {
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer): ArrayBuffer
    close(): void
}

export declare class UnZlibOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
}

export declare class UnGzipOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
}

export declare class InflaterOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
}

export declare class ZlibInputStreamToArkts {
    readHasEnd(): boolean
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer, onceInput: boolean): ArrayBuffer
    close(): void
    finish(): void
}

export declare class GzipInputStreamToArkts {
    readHasEnd(): boolean
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer, onceInput: boolean): ArrayBuffer
    close(): void
    finish(): void
}

export declare class DeflaterInputStreamToArkts {
    readHasEnd(): boolean
    writeToInputStream(outBuf: ArrayBuffer): void
    read(outBuf: ArrayBuffer, onceInput: boolean): ArrayBuffer
    close(): void
    finish(): void
}

export declare class ZlibOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
    finish(): void
}

export declare class GzipOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
    finish(): void
}

export declare class DeflaterOutputStreamToArkts {
    write(inBuf: ArrayBuffer): number
    getOutputBytes(): ArrayBuffer
    close(): void
    finish(): void
}

export declare class FastAutoDeCompressArkts {
    getRandomString(): string
    finish(): void
    setDictionary(dict: ArrayBuffer): void
    execute(): void
    getRemaining(): number
}

export declare class FastDeCompressArkts {
    getRandomString(): string
    finish(): void
    setDictionary(dict: ArrayBuffer): void
    execute(): void
    getRemaining(): number
}

export declare class CompressStreamArkts {
    setDictionary(dict: ArrayBuffer): void
    write(inBuf: ArrayBuffer): void
    getOutputBytes(): ArrayBuffer
    getRemainLength(): number
    getErrorCode(): number
    getOutputAllBytes(): ArrayBuffer
    flush(): void
    close(): void
    clear(): void
}

export declare class DecompressStreamArkts {
    setDictionary(dict: ArrayBuffer): void
    write(inBuf: ArrayBuffer): void
    getOutputBytes(): ArrayBuffer
    getRemainLength(): number
    getOutputAllBytes(): ArrayBuffer
    getRemaining(): number
    getErrorCode(): number
    flush(): void
    close(): void
    clear(): void
}


export declare class FastCompressArkts {
    getRandomString(): string
    setDictionary(dict: ArrayBuffer): void
    finish(): void
    execute(): void
}

export declare interface CustomLib {
    FastCompressArkts: {new (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number): FastCompressArkts}
    FastDeCompressArkts: {new (wrap: number): FastDeCompressArkts}
    FastAutoDeCompressArkts: {new (): FastAutoDeCompressArkts}
    CompressStreamArkts: {new (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number): CompressStreamArkts}
    DecompressStreamArkts: {new (wrap: number): DecompressStreamArkts}
    DeflaterOutputStreamToArkts: {new (): DeflaterOutputStreamToArkts}
    GzipOutputStreamToArkts: {new (): GzipOutputStreamToArkts}
    ZlibOutputStreamToArkts: {new (): ZlibOutputStreamToArkts}
    DeflaterInputStreamToArkts: {new (): DeflaterInputStreamToArkts}
    GzipInputStreamToArkts: {new (): GzipInputStreamToArkts}
    ZlibInputStreamToArkts: {new (): ZlibInputStreamToArkts}
    InflaterOutputStreamToArkts: {new (): InflaterOutputStreamToArkts}
    UnGzipOutputStreamToArkts: {new (): UnGzipOutputStreamToArkts}
    UnZlibOutputStreamToArkts: {new (): UnZlibOutputStreamToArkts}
    InflaterInputStreamToArkts: {new (): InflaterInputStreamToArkts}
    UnGzipInputStreamToArkts: {new (): UnGzipInputStreamToArkts}
    UnZlibInputStreamToArkts: {new (): UnZlibInputStreamToArkts}
    SlowGzipStreamToArkts: {new (level: number): SlowGzipStreamToArkts}
    SlowUnGzipStreamToArkts: {new (): SlowUnGzipStreamToArkts}
    FastUnGzipStreamToArkts: {new (): FastUnGzipStreamToArkts}
    FastInflateStreamToArkts: {new (): FastInflateStreamToArkts}
    FastGzipStreamToArkts: {new (level: number): FastGzipStreamToArkts}
    FastDeflateStreamToArkts: {new (level: number): FastDeflateStreamToArkts}
    FastZlibStreamToArkts: {new (level: number): FastZlibStreamToArkts}
    FastUnZlibStreamToArkts: {new (): FastUnZlibStreamToArkts}
    FastDeflaterOutputStreamToArkts: {new (): FastDeflaterOutputStreamToArkts}
    FastGzipOutputStreamToArkts: {new (): FastGzipOutputStreamToArkts}
    FastZlibOutputStreamToArkts: {new (): FastZlibOutputStreamToArkts}
    FastDeflaterInputStreamToArkts: {new (): FastDeflaterInputStreamToArkts}
    FastGzipInputStreamToArkts: {new (): FastGzipInputStreamToArkts}
    FastZlibInputStreamToArkts: {new (): FastZlibInputStreamToArkts}
    FastInflaterOutputStreamToArkts: {new (): FastInflaterOutputStreamToArkts}
    FastUnGzipOutputStreamToArkts: {new (): FastUnGzipOutputStreamToArkts}
    FastUnZlibOutputStreamToArkts: {new (): FastUnZlibOutputStreamToArkts}
    FastInflaterInputStreamToArkts: {new (): FastInflaterInputStreamToArkts}
    FastUnGzipInputStreamToArkts: {new (): FastUnGzipInputStreamToArkts}
    FastUnZlibInputStreamToArkts: {new (): FastUnZlibInputStreamToArkts}
}