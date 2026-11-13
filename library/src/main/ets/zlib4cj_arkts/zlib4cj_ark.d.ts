export declare class FastCompressArkts {
    getRandomString(): string
    setDictionary(dict:ArrayBuffer): void
    execute(): void
    finish(): void
}
export declare class FastDeCompressArkts {
    getRandomString(): string
    setDictionary(dict:ArrayBuffer): void
    execute(): void
    getRemaining(): number
    finish(): void
}
export declare class FastAutoDeCompressArkts {
    getRandomString(): string
    setDictionary(dict:ArrayBuffer): void
    execute(): void
    getRemaining(): number
    finish(): void
}

export declare class CompressStreamArkts {
    setDictionary(dict:ArrayBuffer): void
    write(inBuf: Uint8Array): void
    getOutputBytes(): Uint8Array
    getRemainLength(): number
    getOutputAllBytes(): Uint8Array
    getErrorCode(): number
    flush(): void
    close(): void
    clear(): void
}

export declare class DecompressStreamArkts {
    setDictionary(dict:ArrayBuffer): void
    write(inBuf: Uint8Array): void
    getOutputBytes(): Uint8Array
    getRemainLength(): number
    getOutputAllBytes(): Uint8Array
    getRemaining(): number
    getErrorCode(): number
    flush(): void
    close(): void
    clear(): void
}

export declare interface CustomLib {
    FastCompressArkts:{new (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number): FastCompressArkts}
    CompressStreamArkts:{new (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number): CompressStreamArkts}
    FastDeCompressArkts:{new (wrap: number): FastDeCompressArkts}
    DecompressStreamArkts:{new (wrap: number): DecompressStreamArkts}
    FastAutoDeCompressArkts:{new (): FastAutoDeCompressArkts}
}

