/*
 * Copyright (C) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import taskpool from '@ohos.taskpool';
import { DataSize, PerformanceResults, PerformanceResultsLP,
    readRawFileUint8Array,
    DEFLATEInputStream, GZIPInputStream, INFLATEInputStream,
    DEFLATEOutputStream, GZIPOutputStream, INFLATEOutputStream,
    UNGZIPInputStream, UNZLIBInputStream, ZLIBInputStream,
    UNGZIPOutputStream, UNZLIBOutputStream, ZLIBOutputStream } from '../../utils/TaskUtil';
import fs from '@ohos.file.fs';
import { BusinessError } from '@kit.BasicServicesKit';
import {
    DeflaterOutputStreamTestTask,
    GzipOutputStreamTestTask,
    ZlibOutputStreamTestTask,
    DeflaterInputStreamTestTask,
    GzipInputStreamTestTask,
    ZlibInputStreamTestTask,
    InflaterOutputStreamTestTask,
    UnGzipOutputStreamTestTask,
    UnZlibOutputStreamTestTask,
    InflaterInputStreamTestTask,
    UnGzipInputStreamTestTask,
    UnZlibInputStreamTestTask,
    WriteRawFilesTask,
} from '../../utils/zlib4cjHybirdTask';
import { buffer, util } from '@kit.ArkTS';
import { GlobalContext } from '../../entryability/GlobalContext';
import hilog from '@ohos.hilog';

interface CompressResult {
    results: PerformanceResults;
    compressedData: Uint8Array;
}

interface CompressResultLP {
    results: PerformanceResultsLP;
    compressedData: Uint8Array;
}



@Entry
@Component
struct zlib4cjTest {
    @State performanceResults: string = ''
    @State isTesting: boolean = false
    @State currentStatus: string = ''

    @State selectedSize: string = '1MB'  // 默认选择1MB
    private compressedData: Uint8Array | null = null

    // 文件大小选项
    private sizeOptions: DataSize[] = [
        { size: '1MB', name: '1MB.txt' },
        { size: '10MB', name: '10MB.txt' },
        { size: '100MB', name: '100MB.txt' }
    ]

    // 从资源文件读取数据
    private readRawFile(fileName: string): Uint8Array {
        let buffer: ArrayBuffer | undefined = undefined;
        try {
            let rawFd = getContext()
                .resourceManager
                .getRawFdSync(fileName);

            buffer = new ArrayBuffer(rawFd.length);
            fs.readSync(rawFd.fd,buffer);
            fs.closeSync(rawFd.fd);
        } catch (error) {
            let code = (error as BusinessError).code;
            let message = (error as BusinessError).message;
            console.error(`读取文件失败, error code: ${code}, message: ${message}.`);
        }
        return new Uint8Array(buffer!);
    }

    // 执行所有大小的性能测试
    async performanceTest(type: string) {
        this.isTesting = true
        this.performanceResults = '开始性能测试...\n'

        const testFiles: DataSize[] = [
            this.sizeOptions.find(option => option.size === this.selectedSize)!
        ]

        try {
            let results: string[] = []
            for (const file of testFiles) {
                this.currentStatus = `正在读取 ${file.name} (${file.size})...`
                this.performanceResults = this.currentStatus + '\n'

                // 从资源文件读取数据
                const testData = readRawFileUint8Array(file.name);

                this.currentStatus = `正在测试 ${file.name} 数据...`
                this.performanceResults = this.currentStatus + '\n'

                let result: PerformanceResultsLP = {
                    deflate: { time: 0, ratio: 0 },
                    gzip: { time: 0, ratio: 0 },
                    zlib: { time: 0 , ratio: 0 },
                    inflate: { time: 0 , ratio: 0 },
                    ungzip: { time: 0 , ratio: 0 },
                    unzlib: { time: 0 , ratio: 0 }
                }

                switch (type) {
                    case DEFLATEOutputStream:
                        const sss = (await taskpool.execute(new taskpool.Task(DeflaterOutputStreamTestTask, testData)) as CompressResultLP);
                        result = sss.results;
                        this.compressedData = sss.compressedData;
                        break;

                    case GZIPOutputStream:
                        const aaa = await taskpool.execute(new taskpool.Task(GzipOutputStreamTestTask, testData)) as CompressResultLP;
                        result = aaa.results;
                        this.compressedData = aaa.compressedData;
                        break;

                    case ZLIBOutputStream:
                        const bbb = await taskpool.execute(new taskpool.Task(ZlibOutputStreamTestTask, testData)) as CompressResultLP;
                        result = bbb.results;
                        this.compressedData = bbb.compressedData;
                        break;

                    case DEFLATEInputStream:
                        const dins = (await taskpool.execute(new taskpool.Task(DeflaterInputStreamTestTask, testData)) as CompressResultLP);
                        result = dins.results;
                        this.compressedData = dins.compressedData;
                        break;

                    case GZIPInputStream: {
                        const gzipin = (await taskpool.execute(new taskpool.Task(GzipInputStreamTestTask, testData)) as CompressResultLP);
                        result = gzipin.results;
                        this.compressedData = gzipin.compressedData;
                        break;
                    }

                    case ZLIBInputStream: {
                        const zlibin = (await taskpool.execute(new taskpool.Task(ZlibInputStreamTestTask, testData)) as CompressResultLP);
                        result = zlibin.results;
                        this.compressedData = zlibin.compressedData;
                        break;
                    }

                    case INFLATEOutputStream: {
                        result = await taskpool.execute(new taskpool.Task(InflaterOutputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }

                    case UNGZIPOutputStream: {
                        result = await taskpool.execute(new taskpool.Task(UnGzipOutputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }

                    case UNZLIBOutputStream: {
                        result = await taskpool.execute(new taskpool.Task(UnZlibOutputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }

                    case INFLATEInputStream: {
                        result = await taskpool.execute(new taskpool.Task(InflaterInputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }

                    case UNGZIPInputStream: {
                        result = await taskpool.execute(new taskpool.Task(UnGzipInputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }

                    case UNZLIBInputStream: {
                        result = await taskpool.execute(new taskpool.Task(UnZlibInputStreamTestTask, this.compressedData)) as PerformanceResultsLP;
                        break;
                    }
                }

                // 根据测试类型显示相应的结果
                let resultString = `\n${file.name} (${file.size}) 测试结果:\n`
                switch (type) {
                    case DEFLATEOutputStream:
                        resultString += `deflate-OutputStream压缩:    ${result.deflate.time}ms (压缩率: ${result.deflate.ratio.toFixed(2)}%)`
                        break;
                    case GZIPOutputStream:
                        resultString += `gzip-OutputStream压缩:       ${result.gzip.time}ms (压缩率: ${result.gzip.ratio.toFixed(2)}%)`
                        break;
                    case ZLIBOutputStream:
                        resultString += `zlib-OutputStream压缩:       ${result.zlib.time}ms (压缩率: ${result.zlib.ratio.toFixed(2)}%)`
                        break;

                    case DEFLATEInputStream:
                        resultString += `deflate-InputStream压缩:    ${result.deflate.time}ms (压缩率: ${result.deflate.ratio.toFixed(2)}%)`
                        break;
                    case GZIPInputStream:
                        resultString += `gzip-InputStream压缩:       ${result.gzip.time}ms (压缩率: ${result.gzip.ratio.toFixed(2)}%)`
                        break;
                    case ZLIBInputStream:
                        resultString += `zlib-InputStream压缩:       ${result.zlib.time}ms (压缩率: ${result.zlib.ratio.toFixed(2)}%)`
                        break;


                    case INFLATEOutputStream:
                        resultString += `inflate-OutputStream解压:    ${result.inflate.time}ms (解压长度: ${result.inflate.ratio})`
                        break;
                    case UNGZIPOutputStream:
                        resultString += `ungzip-OutputStream解压:     ${result.ungzip.time}ms (解压长度: ${result.ungzip.ratio})`
                        break;
                    case UNZLIBOutputStream:
                        resultString += `unzlib-OutputStream解压:     ${result.unzlib.time}ms (解压长度: ${result.unzlib.ratio})`
                        break;

                    case INFLATEInputStream:
                        resultString += `inflate-InputStream解压:    ${result.inflate.time}ms (解压长度: ${result.inflate.ratio})`
                        break;
                    case UNGZIPInputStream:
                        resultString += `ungzip-InputStream解压:     ${result.ungzip.time}ms (解压长度: ${result.ungzip.ratio})`
                        break;
                    case UNZLIBInputStream:
                        resultString += `unzlib-InputStream解压:     ${result.unzlib.time}ms (解压长度: ${result.unzlib.ratio})`
                        break;



                }


                results.push(resultString)
            }

            this.currentStatus = '测试完成'
            this.performanceResults = results.join('\n')
            hilog.error(0x00123, '测试完成', this.performanceResults)
        } catch (error) {
            this.currentStatus = '测试失败'
            this.performanceResults = `测试失败: ${error.message}`
        } finally {
            this.isTesting = false
        }
    }

    build() {
        Flex({ direction: FlexDirection.Column, alignItems: ItemAlign.Center, justifyContent: FlexAlign.Start }) {
            Scroll() {
                Column({ space: 12 }) {
                    // 添加文件大小选择器
                    Text('选择测试文件大小：')
                        .fontSize(16)
                        .fontWeight(FontWeight.Bold)
                        .margin({ top: 20 })

                    Row() {
                        ForEach(this.sizeOptions, (item: DataSize) => {
                            Row() {
                                Radio({ value: item.size, group: 'fileSize' })
                                    .checked(this.selectedSize === item.size)
                                    .onChange((isChecked: boolean) => {
                                        if (isChecked) {
                                            this.selectedSize = item.size
                                        }
                                    })
                                Text(item.size)
                                    .fontSize(14)
                                    .margin({ left: 8 })
                            }
                        })
                    }
                    .width('100%')
                    .justifyContent(FlexAlign.SpaceEvenly)
                    .margin({ top: 8, bottom: 20 })

                    // 添加性能测试按钮
                    Row({ space: 5 }) {
                        Button('DeflaterOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .margin(20)
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .padding({ left: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(DEFLATEOutputStream)
                            })

                        Button('InflaterOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .margin(20)
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .padding({ left: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(INFLATEOutputStream)
                            })
                    }

                    Row({ space: 5 }) {
                        Button('GzipOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(GZIPOutputStream)
                            })

                        Button('UnGzipOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(UNGZIPOutputStream)
                            })
                    }

                    Row({ space: 5 }) {
                        Button('ZlibOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(ZLIBOutputStream)
                            })

                        Button('UnZlibOutputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(UNZLIBOutputStream)
                            })
                    }

                    Row({ space: 5 }) {
                        Button('DeflaterInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(DEFLATEInputStream)
                            })

                        Button('InflaterInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(INFLATEInputStream)
                            })
                    }

                    Row({ space: 5 }) {
                        Button('GzipInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(GZIPInputStream)
                            })

                        Button('GunzipInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(UNGZIPInputStream)
                            })
                    }

                    Row({ space: 5 }) {
                        Button('ZlibInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(ZLIBInputStream)
                            })

                        Button('UnZlibInputStream', { type: ButtonType.Normal })
                            .fontSize(18)
                            .fontColor('#000')
                            .height(30)
                            .width(150)
                            .margin({ top: 10 })
                            .backgroundColor('#12939f')
                            .enabled(!this.isTesting)
                            .onClick(() => {
                                this.performanceTest(UNZLIBInputStream)
                            })
                    }


                    // 显示当前状态
                    if (this.currentStatus) {
                        Text(this.currentStatus)
                            .fontSize(16)
                            .fontWeight(FontWeight.Bold)
                            .margin({ top: 12 })
                    }

                    // 显示性能测试结果
                    if (this.performanceResults) {
                        Text(this.performanceResults)
                            .fontSize(16)
                            .margin({ top: 20, bottom: 20 })
                            .padding(16)
                            .backgroundColor('#f5f5f5')
                            .width('90%')
                    }
                }.justifyContent(FlexAlign.Center)
            }
        }
    }
}