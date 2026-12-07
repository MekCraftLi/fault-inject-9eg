/**
 * @file    sd_storage.hpp
 * @brief   基于 Xilinx FatFs (xilffs) 的 SD 卡文件加载与日志写入驱动
 *          参考学长 7045 工程格式:
 *          - 读取 ebd.bin: 每条 4 字节小端 uint32_t LFA 地址
 *          - 写入 fi_log.csv / fi_sum.txt: 逐点注错记录与汇总报告
 */

#ifndef ZYNQ_FAULT_TEST_SD_STORAGE_HPP
#define ZYNQ_FAULT_TEST_SD_STORAGE_HPP

#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include "ff.h"
#include "xil_printf.h"

namespace sd {

class SdStorage {
public:
    bool mount(const char* drivePath = "0:/") {
        FRESULT rc = f_mount(&fatfs_, drivePath, 1);
        if (rc != FR_OK) {
            xil_printf("[SD] f_mount(\"%s\") failed, rc=%d\r\n", drivePath, static_cast<int>(rc));
            mounted_ = false;
            return false;
        }
        mounted_ = true;
        xil_printf("[SD] Mounted \"%s\" OK.\r\n", drivePath);
        return true;
    }

    bool isMounted() const { return mounted_; }

    /**
     * @brief 读取二进制 ebd.bin (每条 4 字节 uint32_t 小端 LFA，与学长 genXilinxFAR 格式一致)
     * @return 成功读取的 LFA 条数，失败返回 0
     */
    uint32_t loadEbdBin(const char* filename, uint32_t* dstBuf, uint32_t maxEntries) {
        if (!mounted_ || dstBuf == nullptr || maxEntries == 0U) {
            return 0U;
        }
        FIL fil;
        FRESULT rc = f_open(&fil, filename, FA_READ);
        if (rc != FR_OK) {
            xil_printf("[SD] f_open(\"%s\") failed, rc=%d\r\n", filename, static_cast<int>(rc));
            return 0U;
        }

        const FSIZE_t fileSize = f_size(&fil);
        uint32_t totalEntries = static_cast<uint32_t>(fileSize / sizeof(uint32_t));
        if (totalEntries > maxEntries) {
            xil_printf("[SD] WARN: %s has %lu entries, clamping to %lu\r\n",
                       filename,
                       static_cast<unsigned long>(totalEntries),
                       static_cast<unsigned long>(maxEntries));
            totalEntries = maxEntries;
        }

        const uint32_t bytesToRead = totalEntries * sizeof(uint32_t);
        UINT bytesRead = 0U;
        rc = f_read(&fil, static_cast<void*>(dstBuf), bytesToRead, &bytesRead);
        f_close(&fil);

        if (rc != FR_OK) {
            xil_printf("[SD] f_read(\"%s\") failed, rc=%d\r\n", filename, static_cast<int>(rc));
            return 0U;
        }

        const uint32_t loaded = static_cast<uint32_t>(bytesRead / sizeof(uint32_t));
        xil_printf("[SD] Loaded %s: %lu bytes (%lu LFA entries)\r\n",
                   filename,
                   static_cast<unsigned long>(bytesRead),
                   static_cast<unsigned long>(loaded));
        return loaded;
    }

    bool openLog(const char* filename) {
        if (!mounted_) {
            return false;
        }
        FRESULT rc = f_open(&logFile_, filename, FA_CREATE_ALWAYS | FA_WRITE);
        if (rc != FR_OK) {
            xil_printf("[SD] openLog(\"%s\") failed, rc=%d\r\n", filename, static_cast<int>(rc));
            logOpen_ = false;
            return false;
        }
        logOpen_ = true;
        linesSinceSync_ = 0U;
        xil_printf("[SD] Opened log file \"%s\" for writing.\r\n", filename);
        return true;
    }

    bool writeLogLine(const char* line) {
        if (!logOpen_ || line == nullptr) {
            return false;
        }
        const UINT len = static_cast<UINT>(strlen(line));
        UINT bw = 0U;
        FRESULT rc = f_write(&logFile_, line, len, &bw);
        if (rc != FR_OK || bw != len) {
            return false;
        }
        ++linesSinceSync_;
        if (linesSinceSync_ >= 64U) {
            f_sync(&logFile_);
            linesSinceSync_ = 0U;
        }
        return true;
    }

    void flushLog() {
        if (logOpen_) {
            f_sync(&logFile_);
            linesSinceSync_ = 0U;
        }
    }

    void closeLog() {
        if (logOpen_) {
            f_sync(&logFile_);
            f_close(&logFile_);
            logOpen_ = false;
        }
    }

    bool writeTextFile(const char* filename, const char* content) {
        if (!mounted_ || content == nullptr) {
            return false;
        }
        FIL fil;
        FRESULT rc = f_open(&fil, filename, FA_CREATE_ALWAYS | FA_WRITE);
        if (rc != FR_OK) {
            return false;
        }
        const UINT len = static_cast<UINT>(strlen(content));
        UINT bw = 0U;
        rc = f_write(&fil, content, len, &bw);
        f_sync(&fil);
        f_close(&fil);
        return (rc == FR_OK && bw == len);
    }

private:
    FATFS    fatfs_{};
    FIL      logFile_{};
    bool     mounted_{false};
    bool     logOpen_{false};
    uint32_t linesSinceSync_{0U};
};

} // namespace sd

#endif // ZYNQ_FAULT_TEST_SD_STORAGE_HPP
