package com.pb.wealth.framework.storage;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 文件上传结果。
 *
 * @author pb-wealth
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class StorageObject {

    private String objectKey;
    private String publicUrl;
    private String contentType;
    private long size;
}
