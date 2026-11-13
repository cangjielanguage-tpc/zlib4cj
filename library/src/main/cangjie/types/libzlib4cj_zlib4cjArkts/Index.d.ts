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
    constructor (wrap: number)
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
    constructor (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number)
}

export declare class FastAutoDeCompressArkts {
    getRandomString(): string
    finish(): void
    setDictionary(dict: ArrayBuffer): void
    execute(): void
    getRemaining(): number
    constructor ()
}

export declare class FastDeCompressArkts {
    getRandomString(): string
    finish(): void
    setDictionary(dict: ArrayBuffer): void
    execute(): void
    getRemaining(): number
    constructor (wrap: number)
}

export declare class FastCompressArkts {
    getRandomString(): string
    setDictionary(dict: ArrayBuffer): void
    finish(): void
    execute(): void
    constructor (level: number, memLevel: number, strategy: number, buffersize: number, wrap: number)
}

