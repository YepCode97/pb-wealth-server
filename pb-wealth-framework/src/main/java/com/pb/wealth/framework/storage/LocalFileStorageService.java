package com.pb.wealth.framework.storage;

import com.pb.wealth.framework.common.BizException;
import com.pb.wealth.framework.common.CommonErrorCode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.UUID;

/**
 * 本地开发文件存储实现（零云依赖，内置路径穿越校验）。
 *
 * @author pb-wealth
 */
@Service
@ConditionalOnProperty(prefix = "pb.storage", name = "type", havingValue = "local", matchIfMissing = true)
public class LocalFileStorageService implements FileStorageService {

    private static final DateTimeFormatter DATE_DIR = DateTimeFormatter.ofPattern("yyyy/MM/dd");

    @Value("${pb.storage.local.base-dir:uploads}")
    private String baseDir;

    @Value("${pb.storage.local.public-url-prefix:/uploads}")
    private String publicUrlPrefix;

    @Override
    public StorageObject upload(String category, String filename, String contentType, InputStream inputStream, long size) {
        String safeCategory = sanitizeCategory(category);
        String ext = extractSafeExtension(filename);
        String objectKey = safeCategory + "/" + LocalDate.now().format(DATE_DIR) + "/" + UUID.randomUUID().toString().replace("-", "") + ext;

        Path root = Paths.get(baseDir).toAbsolutePath().normalize();
        Path target = root.resolve(objectKey).normalize();
        if (!target.startsWith(root)) {
            throw new BizException(CommonErrorCode.BAD_REQUEST, "非法文件路径");
        }
        try {
            Files.createDirectories(target.getParent());
            Files.copy(inputStream, target, StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new BizException(CommonErrorCode.INTERNAL_ERROR, "本地文件写入失败");
        }
        String prefix = publicUrlPrefix.endsWith("/") ? publicUrlPrefix.substring(0, publicUrlPrefix.length() - 1) : publicUrlPrefix;
        return new StorageObject(objectKey, prefix + "/" + objectKey, contentType, size);
    }

    private String sanitizeCategory(String category) {
        if (category == null || category.isBlank()) {
            return "misc";
        }
        String cleaned = category.replaceAll("[^a-zA-Z0-9_-]", "");
        return cleaned.isBlank() ? "misc" : cleaned.toLowerCase();
    }

    private String extractSafeExtension(String filename) {
        if (filename == null || !filename.contains(".")) {
            return "";
        }
        String ext = filename.substring(filename.lastIndexOf('.')).replaceAll("[^a-zA-Z0-9.]", "").toLowerCase();
        return ext.length() > 10 ? "" : ext;
    }
}
