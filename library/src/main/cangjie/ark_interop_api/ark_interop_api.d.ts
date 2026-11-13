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
}