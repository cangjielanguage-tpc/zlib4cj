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
import { DataSize, DEFLATE, GZIP, INFLATE, PerformanceResults,
    readRawFileUint8Array,
    UNGZIP, UNZLIB, ZLIB } from '../../utils/TaskUtil';
import fs from '@ohos.file.fs';
import { BusinessError } from '@kit.BasicServicesKit';
import {
    pakoDeflateTestTask,
    pakoGzipTestTask,
    pakoInflateTestTask,
    pakoUnGzipTestTask,
    pakoUnZlibTestTask,
    pakoZlibTestTask,
    WriteRawFilesTask,
} from '../../utils/pakoHybirdTask';
import { buffer, util } from '@kit.ArkTS';
import { GlobalContext } from '../../entryability/GlobalContext';
import hilog from '@ohos.hilog';

interface CompressResult {
    results: PerformanceResults;
    compressedData: Uint8Array;
}



@Entry
@Component
struct pako4cjTest {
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

                let result: PerformanceResults = {
                    deflate: { time: 0, ratio: 0 },
                    gzip: { time: 0, ratio: 0 },
                    zlib: { time: 0 , ratio: 0 },
                    inflate: { time: 0 },
                    ungzip: { time: 0 },
                    unzlib: { time: 0 }
                }

                switch (type) {
                    case DEFLATE:
                        const sss = (await taskpool.execute(new taskpool.Task(pakoDeflateTestTask, testData)) as CompressResult);
                        result = sss.results;
                        this.compressedData = sss.compressedData;
                        break;

                    case INFLATE: {
                        result = await taskpool.execute(new taskpool.Task(pakoInflateTestTask, this.compressedData)) as PerformanceResults;
                        break;
                    }

                    case GZIP:
                        const aaa = await taskpool.execute(new taskpool.Task(pakoGzipTestTask, testData)) as CompressResult;
                        result = aaa.results;
                        this.compressedData = aaa.compressedData;
                        break;

                    case UNGZIP: {
                        result = await taskpool.execute(new taskpool.Task(pakoUnGzipTestTask, this.compressedData)) as PerformanceResults;
                        break;
                    }

                    case ZLIB:
                        const bbb = await taskpool.execute(new taskpool.Task(pakoZlibTestTask, testData)) as CompressResult;
                        result = bbb.results;
                        this.compressedData = bbb.compressedData;
                        break;

                    case UNZLIB: {
                        result = await taskpool.execute(new taskpool.Task(pakoUnZlibTestTask, this.compressedData)) as PerformanceResults;
                        break;
                    }
                }

                // 根据测试类型显示相应的结果
                let resultString = `\n${file.name} (${file.size}) 测试结果:\n`
                switch (type) {
                    case DEFLATE:
                        resultString += `deflate压缩:    ${result.deflate.time}ms (压缩率: ${result.deflate.ratio.toFixed(2)}%)`
                        break;
                    case INFLATE:
                        resultString += `inflate解压:    ${result.inflate.time}ms`
                        break;
                    case GZIP:
                        resultString += `gzip压缩:       ${result.gzip.time}ms (压缩率: ${result.gzip.ratio.toFixed(2)}%)`
                        break;
                    case UNGZIP:
                        resultString += `ungzip解压:     ${result.ungzip.time}ms`
                        break;
                    case ZLIB:
                        resultString += `zlib压缩:       ${result.zlib.time}ms (压缩率: ${result.zlib.ratio.toFixed(2)}%)`
                        break;
                    case UNZLIB:
                        resultString += `unzlib解压:     ${result.unzlib.time}ms`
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
                    Button('pako deflate 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(DEFLATE)
                        })

                    Button('pako INFLATE 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(INFLATE)
                        })

                    Button('pako gzip 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(GZIP)
                        })

                    Button('pako UNGZIP 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(UNGZIP)
                        })

                    Button('pako zlib 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(ZLIB)
                        })

                    Button('pako UNZLIB 性能测试', { type: ButtonType.Normal })
                        .fontSize(18)
                        .fontColor('#000')
                        .height(30)
                        .width(300)
                        .margin({ top: 10 })
                        .backgroundColor('#12939f')
                        .enabled(!this.isTesting)
                        .onClick(() => {
                            this.performanceTest(UNZLIB)
                        })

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