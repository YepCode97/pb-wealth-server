package com.pb.wealth.framework.storage;

import java.io.InputStream;

/**
 * 文件存储抽象 SPI（业务层仅依赖本接口，隔离本地开发与腾讯云 COS 实现）。
 *
 * @author pb-wealth
 */
public interface FileStorageService {

    /**
     * 上传对象并返回规范对象键与公有访问 URL。
     *
     * @param category    业务目录前缀（如 banner / article / video）
     * @param filename    原始文件名（仅用于提取安全后缀，不得直接拼路径）
     * @param contentType MIME 类型
     * @param inputStream 文件内容流
     * @param size        文件字节大小
     * @return 上传结果
     */
    StorageObject upload(String category, String filename, String contentType, InputStream inputStream, long size);
}
