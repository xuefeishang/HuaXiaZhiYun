package com.huaxiazhiyun.shared.file.support;

import com.huaxiazhiyun.shared.file.FileStorageException;
import java.io.IOException;
import java.io.InputStream;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;

public record FileContent(byte[] bytes, String sha256) {

    public static FileContent read(InputStream inputStream) {
        try {
            byte[] bytes = inputStream.readAllBytes();
            return new FileContent(bytes, sha256Hex(bytes));
        } catch (IOException ex) {
            throw new FileStorageException("Failed to read file content", ex);
        }
    }

    public static String sha256Hex(byte[] bytes) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(bytes);
            StringBuilder builder = new StringBuilder(hash.length * 2);
            for (byte value : hash) {
                builder.append(String.format("%02x", value));
            }
            return builder.toString();
        } catch (NoSuchAlgorithmException ex) {
            throw new FileStorageException("SHA-256 algorithm is unavailable", ex);
        }
    }
}
